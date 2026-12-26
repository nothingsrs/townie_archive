module SimsHelper
  # "Young adult · She / her"
  def sim_summary(sim)
    [ sim.age.humanize, sim.pronouns ].compact.join(" · ")
  end

  # "Self-Employed" shows what the player typed in, if anything
  def career_name(sim)
    return "No career" unless sim.career

    sim.occupation || sim.career.name
  end

  # "Education", with small letters after it for "Florist, Self-Employed" or a part-time job. A link to add one if there's none.
  def career_fact(sim)
    return add_basics_link(sim, "Add a career") unless sim.career

    note = sim.occupation ? sim.career.name : sim.career.kind
    safe_join([ career_name(sim), (tag.small(note) unless note == "Full-time") ].compact, " ")
  end

  def aspiration_fact(sim)
    return add_basics_link(sim, "Add an aspiration") unless sim.aspiration

    safe_join([ sim.aspiration.name, " ", tag.small(sim.aspiration.category) ])
  end

  # The most committed romance from their relationships, such as { "Husband" => a link }, or Single. Children don't have one.
  def partner_fact(sim)
    return {} if sim.young?

    partner = sim.partner_relationship
    return { "Relationship status" => "Single" } unless partner

    { partner.label_for(sim) => link_to(partner.other_than(sim).name, partner.other_than(sim)) }
  end

  # The family's household has its own pop-up, so its row has its own link
  def household_fact(sim)
    label = sim.household ? "Change" : "Choose a household"
    change = link_to(label, edit_sim_section_path(sim, "household"), class: sim.household ? "fact-link" : "fact-add", data: { turbo_frame: "modal" },
                     aria: { label: "#{label.split.first} #{sim.first_name}'s household" })
    sim.household ? safe_join([ link_to(sim.household.name, sim.household), " ", change ]) : change
  end

  # What's behind the page, and what the picker shows: data-colors, data-background and data-letters for looks.css
  def look_data(sim)
    { colors: sim.look_colors, background: sim.look_background, letters: sim.look_letters }
  end

  def age_options
    Sim.ages.keys.map { |age| [ age.humanize, age ] }
  end

  # The Sims filter. Statuses come from each Sim's relationships.
  def relationship_filter_options
    [ [ "Married or partnered (young adult and older)", "couple" ], [ "Married", "married" ], [ "Engaged", "engaged" ],
      [ "Partnered or promised", "partnered" ], [ "Single", "single" ] ]
  end

  def life_state_options(selected, filter: false)
    occults = filter ? [ [ "Any occult", "occult" ], *Sim::OCCULTS ] : Sim::OCCULTS

    options_for_select([ "Sim" ], selected) +
      grouped_options_for_select({ "Occults" => occults, "Other" => Sim::OTHER_LIFE_STATES }, selected)
  end

  # Each option says which ages can take it, so the form can offer only what fits the Sim's age
  def career_options(selected)
    careers = Career.jobs.order(:position).group_by(&:kind)
    groups = Career::JOB_KINDS.filter_map { |kind| [ kind, careers[kind].map { |career| career_option(career) } ] if careers[kind] }

    grouped_options_for_select(groups, selected)
  end

  # After-school activities for children and teens, or university activities for students.
  # With no kind, it lists both, grouped, for the Sims list filter.
  def activity_options(selected, kind = nil)
    unless kind
      groups = { "After-school activity" => "After-school (children and teens)", "University activity" => "University" }
      activities = Career.activities.order(:position).group_by(&:kind)
      return grouped_options_for_select(groups.filter_map { |name, label| [ label, activities[name].map { |activity| career_option(activity) } ] if activities[name] }, selected)
    end

    activities = Career.where(kind: kind).order(:position)
    activities = activities.or(Career.where(id: selected)) if selected

    options_for_select(activities.map { |activity| career_option(activity) }, selected)
  end

  def university_status_options = Sim.university_statuses.keys.map { |status| [ status.humanize, status ] }
  def university_options = Sim::UNIVERSITIES.invert.to_a

  # Each degree says where it's distinguished, so the checkbox only shows when it applies
  def degree_options(selected)
    options_for_select(Degree.order(:position).map { |degree| [ degree.name, degree.id, { data: { distinguished_at: degree.distinguished_at.join(" ") } } ] }, selected)
  end

  # "Enrolled · Foxbury Institute"
  # "Distinguished, with honors"
  def degree_note(sim)
    notes = [ ("distinguished" if sim.distinguished?), ("with honors" if sim.honors?) ].compact
    notes.join(", ").upcase_first.presence
  end

  def career_option(career)
    [ career.name, career.id, { data: { ages: career.ages.join(" ") } } ]
  end

  # "Pip is a child, but Barista is for teens and older."
  def misfit_sentence(sim, choice)
    "#{sim.first_name} is #{sim.age.humanize.downcase.then { |age| age.match?(/\A[aeiou]/) ? "an #{age}" : "a #{age}" }}, but #{choice.name} is for #{choice.ages_label}."
  end

  # Grouped by category, with the ones for children and teens on their own at the end
  def aspiration_options(selected)
    everyone, younger = Aspiration.order(:name).partition { |aspiration| aspiration.age == "Teen and older" }
    groups = everyone.group_by(&:category).sort + younger.group_by(&:age).sort

    grouped_options_for_select(
      groups.map { |label, aspirations| [ label, aspirations.map { |aspiration| [ aspiration.name, aspiration.id ] } ] },
      selected
    )
  end

  CAS_GROUP_ORDER = %w[Emotional Hobby Lifestyle Social].freeze

  # Traits for the picker, by heading: { "Emotional" => [traits], ... }
  def trait_groups(scope)
    groups = scope.order(:name).group_by(&:group)
    groups.sort_by { |name, _| [ CAS_GROUP_ORDER.index(name) || CAS_GROUP_ORDER.size, name ] }.to_h
  end

  private

  def add_basics_link(sim, text)
    link_to text, edit_sim_section_path(sim, "basics"), class: "fact-add", data: { turbo_frame: "modal" }
  end
end
