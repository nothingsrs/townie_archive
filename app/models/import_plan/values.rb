# Reads the cells of an import, and collects the problems it finds in them.
module ImportPlan::Values
  AGE_NAMES = { "ya" => "young_adult", "baby" => "infant", "newborn" => "infant", "kid" => "child", "teenager" => "teen" }.freeze

  private

  def ages = @ages ||= labels(Sim.ages.keys).merge(AGE_NAMES)
  def relationships = @relationships ||= labels(Sim.relationship_statuses.keys).merge("na" => "not_applicable")
  def life_states = @life_states ||= Sim::LIFE_STATES.index_by { |name| Import.simplify(name) }.merge("human" => "Sim")
  def species_names = @species_names ||= labels(Pet.species.keys)
  def careers = @careers ||= Career.order(:name).index_by { |career| Import.simplify(career.name) }.merge("nocareer" => false, "none" => false, "unemployed" => false)
  def activities = @activities ||= Career.activities.order(:name).index_by { |activity| Import.simplify(activity.name) }
  def university_statuses = @university_statuses ||= labels(Sim.university_statuses.keys).merge("student" => "enrolled", "yes" => "enrolled", "no" => "not_enrolled", "graduate" => "graduated")
  def universities = @universities ||= Sim::UNIVERSITIES.to_h { |key, name| [ Import.simplify(name), key ] }.merge("britechester" => "britechester", "foxbury" => "foxbury", "ub" => "britechester")
  def degrees = @degrees ||= Degree.order(:name).index_by { |degree| Import.simplify(degree.name) }
  def aspirations = @aspirations ||= Aspiration.order(:name).index_by { |aspiration| Import.simplify(aspiration.name) }
  def labels(keys) = keys.index_by { |key| Import.simplify(key) }

  # Looks a cell up in { simplified name => value }. The same mistake on many rows is one problem, with one fix.
  def choice(row, field, label, choices, otherwise: "It will be left blank.")
    text = row[field] || return
    key = "value.#{label}.#{text.downcase}"

    [ text, @import.fixes[key] ].compact.map { |answer| Import.simplify(answer) }.each do |answer|
      return choices[answer] if choices.key?(answer)
    end

    add_problem key, label, "“#{text.truncate(40)}” isn't recognized. #{otherwise}", options: choice_names(choices), row: row
    nil
  end

  # What the Fix menu shows, without the extra spellings
  def choice_names(choices)
    choices.values.uniq.map do |value|
      case value
      when false then "No career"
      when /[A-Z]/ then value
      when String then value.humanize
      else value.name
      end
    end
  end

  def yes?(row, field, label)
    choice(row, field, label, { "yes" => "Yes", "y" => "Yes", "true" => "Yes", "1" => "Yes", "x" => "Yes",
                                "no" => "No", "n" => "No", "false" => "No", "0" => "No" }, otherwise: "It will be No.") == "Yes"
  end

  # Accepts "§98,000" as well as "98000"
  def number(row, field, range, label, otherwise: "It will be left blank.")
    text = row[field] || return
    key = "value.#{label}.#{text.downcase}"

    [ text, @import.fixes[key] ].compact.each do |answer|
      digits = answer.gsub(/[§$,\s]/, "")
      return digits.to_i if digits.match?(/\A\d{1,12}\z/) && range.cover?(digits.to_i)
    end

    add_problem key, label, "“#{text.truncate(40)}” isn't a number from #{range.min.to_fs(:delimited)} to #{range.max.to_fs(:delimited)}. #{otherwise}", options: nil, row: row
    nil
  end

  def needed(row, field, description)
    key = "row.#{row.key}.#{field}"
    value = row[field] || @import.fixes[key]
    return value if value

    add_problem key, row.title, "Missing #{description}. It will be skipped.", options: nil
    nil
  end

  # Names ignore capitals and extra spaces
  def key_for(text) = text.squish.downcase

  def add_problem(key, title, text, options: [], row: nil)
    return @shared[key].rows << row.title if row && @shared[key]

    problem = ImportProblem.new(key: key, title: title, text: text, options: options, rows: [ row&.title || title ])
    @shared[key] = problem if row
    @problems << problem
  end

  # Something an export points to that isn't here, such as a club's leader
  def missing(row, label, name, outcome)
    add_problem "missing.#{label}.#{key_for(name)}", label, "We couldn't find “#{name.truncate(60)}”. #{outcome}", row: row
    nil
  end

  # A rule from the app itself, such as a name that's too long
  def valid?(row, record, except: nil)
    record.valid?
    errors = record.errors.reject { |error| Array(except).include?(error.attribute) }
    return true if errors.empty?

    add_problem "invalid.#{row.key}", row.title, "#{errors.map(&:full_message).to_sentence}. It will be skipped."
    false
  end
end
