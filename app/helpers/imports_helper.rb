module ImportsHelper
  # Opens "Make a copy" in Google Sheets. The sheet has to stay shared with anyone who has the link.
  TEMPLATE_COPY_URL = "https://docs.google.com/spreadsheets/d/1l2ORnW58xBo9EB7l8KgLecvuuhJiOw4YSqt8-qrGVt4/copy".freeze
  TEMPLATE_FILE = "/townie-archive-import-template.xlsx".freeze

  # The first filled-in cell of a column, so it's easy to recognize
  def column_example(tab, column)
    tab["rows"].lazy.filter_map { |_, cells| cells[column] }.first
  end

  def field_options(kind, selected)
    options_for_select([ [ "Skip this column", "" ], *Import::FIELDS.fetch(kind, {}).invert.to_a ], selected)
  end

  # "142 Sims, 18 households, and 23 pets"
  def import_summary(plan, except: [])
    plan.additions.except(*except).filter_map { |name, count| pluralize(count, name) if count.positive? }.to_sentence
  end

  # "Sims, row 12; Sims, row 40; and 3 more", for a problem that several rows share
  def problem_rows(problem)
    return if problem.rows.one? && problem.rows.first == problem.title
    return if problem.key.start_with?("repeat.")

    shown = problem.rows.first(3)
    shown << "and #{problem.rows.size - 3} more" if problem.rows.size > 3
    shown.join("; ")
  end
end
