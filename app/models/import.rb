# A spreadsheet on its way into a save. It remembers the rows, the matched columns and any fixes
# between steps, and is deleted once everything is in.
#
# Each tab looks like this:
#   { "name" => "Sims", "kind" => "sims", "headers" => [ "Name", "Age" ],
#     "columns" => [ "full_name", "age" ], "rows" => [ [ 2, [ "Odessa Hartwell", "Elder" ] ] ] }
class Import < ApplicationRecord
  MAX_ROWS = 5000
  KINDS = { "sims" => "Sims", "households" => "Households", "pets" => "Pets" }.freeze

  # What each kind can have. The labels are the import template's headings.
  FIELDS = {
    "sims" => {
      "first_name" => "First name", "last_name" => "Last name", "full_name" => "First and last name", "pronouns" => "Pronouns",
      "age" => "Age", "life_state" => "Life state", "career" => "Career",
      "occupation" => "Occupation", "school_activity" => "School activity", "aspiration" => "Aspiration",
      "university_status" => "University", "university" => "School", "degree" => "Degree", "distinguished" => "Distinguished", "honors" => "Honors", "household" => "Household",
      "traits" => "Traits", "skills" => "Skills", "look" => "Page look",
      "notes" => "Notes", "id" => "ID from an export"
    },
    "households" => {
      "name" => "Household name", "world" => "World", "lot" => "Lot", "unit" => "Unit", "funds" => "Funds",
      "generation" => "Generation", "roommates" => "Roommates", "ea_family" => "EA family",
      "look" => "Page look", "notes" => "Notes", "id" => "ID from an export"
    },
    "pets" => { "name" => "Pet name", "species" => "Species", "household" => "Household", "breed" => "Breed" }
  }.freeze

  # Other headings people are likely to use
  ALSO_KNOWN_AS = {
    "sims" => {
      "full_name" => %w[name sim simname fullname], "last_name" => %w[surname familyname],
      "age" => %w[lifestage agegroup], "life_state" => %w[type occult occulttype], "career" => %w[job careertrack], "school_activity" => %w[activity afterschoolactivity universityactivity extracurricular],
      "university_status" => %w[universitystatus enrolled college], "university" => %w[universityname collegename schoolname], "degree" => %w[major],
      "household" => %w[family householdname], "notes" => %w[note comments comment description],
      "traits" => %w[trait personality personalitytraits], "skills" => %w[skill skilllevels],
      "id" => %w[id]
    },
    "households" => {
      "name" => %w[name household family familyname], "lot" => %w[home house lotname], "funds" => %w[money simoleons householdfunds],
      "notes" => %w[note comments comment description], "id" => %w[id]
    },
    "pets" => { "name" => %w[name pet], "species" => %w[type animal], "household" => %w[family owner householdname] }
  }.freeze

  # Without one of these, a row can't be added
  NEEDED = {
    "sims" => [ %w[first_name full_name] ], "households" => [ %w[name] ], "pets" => [ %w[name], %w[species], %w[household] ]
  }.freeze

  TEMPLATE_HELP = %w[starthere example lists].freeze # tabs that never hold anything to import

  # The other tabs in an export, with the headings that prove that's what they are.
  # Nobody types these by hand, so their columns don't need matching.
  BACKUP_TABS = {
    "About this save" => [ "Save" ], "Lots" => [ "World", "Lot" ], "Units" => [ "World", "Lot", "Unit" ],
    "Small businesses" => [ "Business name", "Owner" ], "Clubs" => [ "Club name" ], "Club members" => [ "Club", "Sim" ],
    "Dynasties" => [ "Dynasty name" ], "Dynasty members" => [ "Dynasty", "Sim", "Role" ],
    "Dynasty relationships" => [ "Dynasty", "Relationship", "Other dynasty" ], "Mods & CC" => [ "Name", "Type", "Category" ],
    "Relationships" => [ "Sim", "Relationship", "Other Sim" ]
  }.freeze

  belongs_to :user
  belongs_to :game_save

  # "Life State" and "life_state" both become "lifestate"
  def self.simplify(text)
    text.to_s.downcase.gsub(/[^[:alnum:]]/, "")
  end

  # Replaces the player's unfinished import, if they have one. Raises SpreadsheetReader::Unreadable
  # with a message for the player. kind is only for pasted cells.
  def self.start(user, source, sheets, kind: nil)
    sheets = sheets.select { |_, rows| rows.many? }
    backup, sheets = sheets.partition { |name, rows| from_export?(name, rows) }
    sheets = sheets.reject { |name, _| TEMPLATE_HELP.include?(simplify(name)) } if sheets.many?
    raise SpreadsheetReader::Unreadable, "We didn't find any rows. The first row should be your headings, with one row below it for each entry." if sheets.empty? && backup.empty?

    check_size(sheets.sum { |_, rows| rows.size - 1 })
    backup.each { |_, rows| check_size(rows.size - 1) }

    transaction do
      where(user: user).delete_all
      create!(
        user: user, game_save: user.open_save, source: source.first(100),
        tabs: sheets.map { |name, rows| build_tab(name, rows, kind, only: sheets.one?) },
        backup: backup.to_h { |name, rows| [ name, { "use" => true, "headers" => rows.first.last, "rows" => rows.drop(1) } ] }
      )
    end
  end

  def self.from_export?(name, rows)
    BACKUP_TABS.key?(name) && (BACKUP_TABS[name] - rows.first.last).empty?
  end
  private_class_method :from_export?

  def self.check_size(rows)
    return if rows <= MAX_ROWS

    raise SpreadsheetReader::Unreadable, "That's #{rows} rows, and the most we can do at once is #{MAX_ROWS}. Try splitting it up."
  end
  private_class_method :check_size

  def self.build_tab(name, rows, kind, only:)
    headers = rows.first.last
    kind ||= guess_kind(name, headers) || ("sims" if only)
    { "name" => name, "kind" => kind, "headers" => headers, "columns" => guess_columns(kind, headers), "rows" => rows.drop(1) }
  end
  private_class_method :build_tab

  # By the tab's name if it's one of ours. Otherwise, whichever kind knows the most of its headings.
  def self.guess_kind(name, headers)
    return simplify(name) if KINDS.key?(simplify(name))

    known = KINDS.keys.index_with { |kind| guess_columns(kind, headers).compact.size }
    best = known.max_by(&:last)
    best.first if best.last.positive?
  end

  # A field for each heading, or nil. Each field is only used once.
  def self.guess_columns(kind, headers)
    return headers.map { nil } unless kind

    used = []
    headers.map do |header|
      field = field_for(kind, simplify(header))
      next if field.nil? || used.include?(field)

      used << field
      field
    end
  end

  def self.field_for(kind, heading)
    FIELDS[kind].keys.find do |field|
      simplify(FIELDS[kind][field]) == heading || ALSO_KNOWN_AS[kind][field]&.include?(heading)
    end
  end
  private_class_method :field_for

  # kinds looks like { "0" => "sims" }, and columns like { "0" => { "3" => "age" } }.
  # backup_tabs lists the tabs from an export to use as well.
  # Returns true if a tab now holds something else, so its columns had to be matched again.
  def match(kinds, columns, backup_tabs = backup.keys)
    changed = false
    backup.each { |name, tab| tab["use"] = backup_tabs.include?(name) }

    tabs.each_with_index do |tab, index|
      kind = kinds[index.to_s].presence_in(KINDS.keys)

      if kind == tab["kind"]
        chosen = columns[index.to_s] || {}
        tab["columns"] = tab["headers"].each_index.map { |column| chosen[column.to_s].presence_in(FIELDS.fetch(kind, {}).keys) }
      else
        changed = true
        tab.merge!("kind" => kind, "columns" => self.class.guess_columns(kind, tab["headers"]))
      end
    end

    save!
    changed
  end

  # What has to change before the columns can be used
  def column_problems
    if tabs.none? { |tab| tab["kind"] } && backup.values.none? { |tab| tab["use"] }
      return [ "Choose what's on at least one tab." ]
    end

    tabs.select { |tab| tab["kind"] }.flat_map do |tab|
      labels = FIELDS[tab["kind"]]
      columns = tab["columns"].compact
      repeats = columns.tally.select { |_, uses| uses > 1 }.keys.map { |field| "#{tab["name"]}: only one column can be “#{labels[field]}”." }
      missing = NEEDED[tab["kind"]].reject { |choices| columns.intersect?(choices) }
                                   .map { |choices| "#{tab["name"]}: choose which column is “#{choices.map { |field| labels[field] }.join("” or “")}”." }
      repeats + missing
    end
  end

  # Every row of one kind, from all the tabs that hold it
  def rows_of(kind)
    tabs.each_with_index.select { |tab, _| tab["kind"] == kind }.flat_map do |tab, index|
      tab["rows"].map do |number, cells|
        values = tab["columns"].zip(cells).to_h.except(nil)
        ImportRow.new(key: "#{index}.#{number}", title: "#{tab["name"]}, row #{number}", values: values)
      end
    end
  end

  # The rows of a tab from an export, with each value under its heading. Empty if it isn't used.
  def backup_rows(name)
    tab = backup[name]
    return [] unless tab && tab["use"]

    tab["rows"].map do |number, cells|
      ImportRow.new(key: "#{name}.#{number}", title: "#{name}, row #{number}", values: tab["headers"].zip(cells).to_h.except(nil))
    end
  end

  # { "Starting season" => "Spring" }, from the export's first tab
  def backup_details
    tab = backup["About this save"]
    tab && tab["use"] ? tab["rows"].to_h { |_, cells| cells.first(2) } : {}
  end

  def plan = @plan ||= ImportPlan.new(self)

  def fix(key, value)
    update!(fixes: fixes.merge(key => value))
    @plan = nil
  end
end
