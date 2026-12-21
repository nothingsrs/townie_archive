module SimsHelper
  CAREER_KINDS = [ "Full-time", "Active", "Part-time", "Freelance", "School or university activity" ].freeze

  # "Young adult · She / her"
  def sim_summary(sim)
    [ sim.age.humanize, sim.pronouns ].compact.join(" · ")
  end

  # "Self-Employed" shows what the player typed in, if anything
  def career_name(sim)
    return "No career" unless sim.career

    sim.occupation || sim.career.name
  end

  def age_options
    Sim.ages.keys.map { |age| [ age.humanize, age ] }
  end

  def relationship_options
    Sim.relationship_statuses.keys.map { |status| [ status.humanize, status ] }
  end

  def life_state_options(selected, filter: false)
    occults = filter ? [ [ "Any occult", "occult" ], *Sim::OCCULTS ] : Sim::OCCULTS

    options_for_select([ "Sim" ], selected) +
      grouped_options_for_select({ "Occults" => occults, "Other" => Sim::OTHER_LIFE_STATES }, selected)
  end

  def career_options(selected)
    careers = Career.order(:position).group_by(&:kind)
    groups = CAREER_KINDS.filter_map { |kind| [ kind, careers[kind].map { |career| [ career.name, career.id ] } ] if careers[kind] }

    grouped_options_for_select(groups, selected)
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
end
