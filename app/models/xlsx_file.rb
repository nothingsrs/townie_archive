# Turns lists of rows into a spreadsheet file. Not a database table.
class XlsxFile
  TYPE = "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
  CELL_LIMIT = 32_767 # the most characters Excel allows in one cell

  TEXT = { font_name: "Arial", sz: 10, alignment: { vertical: :top, wrap_text: true } }.freeze
  HEADING = { font_name: "Arial", sz: 10, b: true, fg_color: "FFFFFF", bg_color: "247A47" }.freeze

  # tabs looks like { "Pets" => [ [ "Pet name", "Species" ], [ "Clover", "Dog" ] ] }, with headings first
  def initialize(tabs)
    @tabs = tabs
  end

  def to_s
    package = Axlsx::Package.new
    text = package.workbook.styles.add_style(**TEXT)
    heading = package.workbook.styles.add_style(**HEADING)

    @tabs.each do |name, rows|
      # Without escape_formulas, a Sim called "=1+1" would run as a formula
      package.workbook.add_worksheet(name: name, escape_formulas: true) do |sheet|
        rows.each_with_index { |row, index| add_row(sheet, row, index.zero? ? heading : text) }
        sheet.column_widths(*widths(rows))
        freeze_headings(sheet)
      end
    end

    package.to_stream.read
  end

  private

  # Naming the types stops text such as "007" from turning into a number
  def add_row(sheet, row, style)
    cells = row.map { |value| value.is_a?(String) ? value.first(CELL_LIMIT) : value }
    sheet.add_row cells, style: style, types: cells.map { |value| value.is_a?(Integer) ? :integer : :string }
  end

  # Wide enough for what's in each column, within reason
  def widths(rows)
    rows.first.each_index.map do |column|
      longest = rows.map { |row| row[column].to_s.each_line.map(&:length).max || 0 }.max
      (longest + 3).clamp(10, 50)
    end
  end

  def freeze_headings(sheet)
    sheet.sheet_view.pane do |pane|
      pane.top_left_cell = "A2"
      pane.state = :frozen
      pane.y_split = 1
      pane.active_pane = :bottom_left
    end
  end
end
