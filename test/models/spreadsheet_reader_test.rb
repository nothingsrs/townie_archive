require "test_helper"

class SpreadsheetReaderTest < ActiveSupport::TestCase
  test "reads pasted cells, with their row numbers" do
    rows = SpreadsheetReader.read_text("First name\tNotes\n\nOdessa\t\"Two\nlines\"\n")
    assert_equal [ [ 1, [ "First name", "Notes" ] ], [ 3, [ "Odessa", "Two\nlines" ] ] ], rows
  end

  test "reads CSV files with commas, semicolons or an older encoding" do
    assert_equal [ "Name", "Age" ], SpreadsheetReader.read_text("\uFEFFName,Age\r\nMira,Teen").first.last
    assert_equal [ "Mira", "Teen" ], SpreadsheetReader.read_text("Name;Age\nMira;Teen").last.last
    assert_equal [ "Na\u00EFka" ], SpreadsheetReader.read_text("Name\nNa\xEFka".b).last.last
  end

  test "reads a spreadsheet file, and turns numbers into plain text" do
    sheets = read(XlsxFile.new("Households" => [ [ "Household name", "Funds" ], [ "Willow Fen", 98_000 ], [ nil, nil ] ], "Empty" => [ [ "Name" ] ]).to_s)

    assert_equal [ "Households", "Empty" ], sheets.keys
    assert_equal [ [ 1, [ "Household name", "Funds" ] ], [ 2, [ "Willow Fen", "98000" ] ] ], sheets["Households"]
  end

  test "every column in the template is matched" do
    template = Rails.public_path.join(ImportsHelper::TEMPLATE_FILE.delete_prefix("/"))
    sheets = read(File.binread(template))

    Import::KINDS.each do |kind, name|
      assert_equal kind, Import.guess_kind(name, sheets[name].first.last)
      assert_not_includes Import.guess_columns(kind, sheets[name].first.last), nil
    end
  end

  test "explains what's wrong with a file" do
    assert_match(/couldn't open/, assert_raises(SpreadsheetReader::Unreadable) { read("not a spreadsheet") }.message)
    assert_match(/xlsx or .csv/, assert_raises(SpreadsheetReader::Unreadable) { read("x", name: "sims.pdf") }.message)
  end

  private

  def read(content, name: "sims.xlsx")
    Tempfile.create([ "upload", File.extname(name) ], binmode: true) do |file|
      file.write(content)
      file.rewind
      SpreadsheetReader.read_file(ActionDispatch::Http::UploadedFile.new(tempfile: file, filename: name))
    end
  end
end
