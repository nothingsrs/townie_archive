# Reads an uploaded file or pasted cells into { tab name => rows }. Not a database table.
# Each row is [ row number, [ cells ] ], with every cell as text. Empty rows are left out.
class SpreadsheetReader
  class Unreadable < StandardError; end

  MAX_SIZE = 5.megabytes
  MAX_UNZIPPED = 60.megabytes # .xlsx files are zipped, and a small one can hide something huge
  MAX_TABS = 30
  MAX_COLUMNS = 60
  MAX_CELL = 10_000

  def self.read_file(file)
    raise Unreadable, "That file is over 5 MB. Try splitting it up." if file.size > MAX_SIZE

    case File.extname(file.original_filename).downcase
    when ".xlsx" then read_xlsx(file.path)
    when ".csv" then { File.basename(file.original_filename, ".*") => read_text(file.read) }
    else raise Unreadable, "Choose a .xlsx or .csv file."
    end
  end

  # Cells copied from a spreadsheet are separated by tabs. CSV files use commas, or sometimes semicolons.
  def self.read_text(text)
    raise Unreadable, "That's over 5 MB. Try a smaller part at a time." if text.bytesize > MAX_SIZE

    text = to_utf8(text)
    first_line = text.each_line.find { |line| line.strip != "" }.to_s
    separator = [ "\t", ",", ";" ].max_by { |character| first_line.count(character) }

    clean(CSV.parse(text, col_sep: separator, liberal_parsing: true).each.with_index(1).map { |row, number| [ number, row ] })
  rescue CSV::MalformedCSVError
    raise Unreadable, "We couldn't read that. Check for an unfinished quote mark."
  end

  def self.read_xlsx(path)
    unzipped = Zip::File.open(path) { |zip| zip.sum(&:size) }
    raise Unreadable, "That file is too big to open. Try splitting it up." if unzipped > MAX_UNZIPPED

    book = Roo::Excelx.new(path, file_warning: :ignore, disable_html_wrapper: true)
    book.sheets.first(MAX_TABS).to_h do |name|
      sheet = book.sheet(name)
      numbers = sheet.first_row ? (sheet.first_row..sheet.last_row) : []
      [ name, clean(numbers.map { |number| [ number, sheet.row(number) ] }) ]
    end
  rescue Unreadable
    raise
  rescue StandardError => error
    Rails.logger.warn "Import failed to read a file: #{error.class}: #{error.message}"
    raise Unreadable, "We couldn't open that file. Try saving it as .xlsx again, or paste your cells instead."
  end
  private_class_method :read_xlsx

  def self.clean(rows)
    rows.filter_map do |number, cells|
      cells = cells.first(MAX_COLUMNS).map { |cell| to_text(cell) }
      [ number, cells ] if cells.any?
    end
  end
  private_class_method :clean

  # Spreadsheets often store 98000 as 98000.0
  def self.to_text(cell)
    cell = cell.to_i if cell.is_a?(Float) && cell.finite? && cell == cell.to_i
    cell.to_s.delete("\u0000").strip.first(MAX_CELL).presence
  end
  private_class_method :to_text

  # Older versions of Excel don't save CSV files as UTF-8
  def self.to_utf8(text)
    utf8 = text.dup.force_encoding("UTF-8")
    utf8 = text.dup.force_encoding("Windows-1252").encode("UTF-8", invalid: :replace, undef: :replace) unless utf8.valid_encoding?
    utf8.delete_prefix("\uFEFF").gsub(/\r\n?/, "\n")
  end
  private_class_method :to_utf8
end
