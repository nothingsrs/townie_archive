require "test_helper"

class UniversityTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:one)
    @odessa = sims(:odessa) # an elder
  end

  test "an enrolled Sim has a school and degree, and distinguished only where the school specializes" do
    patch sim_url(@odessa), params: { sim: { university_status: "enrolled", university: "foxbury", degree_id: degrees(:physics).id, distinguished: "1" } }
    @odessa.reload
    assert_equal [ "enrolled", "foxbury", degrees(:physics), true ], [ @odessa.university_status, @odessa.university, @odessa.degree, @odessa.distinguished ]

    follow_redirect!
    assert_select "h2", "University"
    assert_select ".stat", /School\s+Foxbury Institute/
    assert_select ".stat", /Degree\s+Physics\s+Distinguished/

    @odessa.update!(university: "britechester")
    assert_not @odessa.distinguished, "Physics isn't distinguished at Britechester"
  end

  test "not enrolled clears the school and degree, and graduated keeps them" do
    @odessa.update!(university_status: "graduated", university: "britechester", degree: degrees(:drama), distinguished: true)
    assert @odessa.distinguished
    @odessa.update!(university_status: "not_enrolled")
    assert_equal [ nil, nil, false ], [ @odessa.university, @odessa.degree, @odessa.distinguished ]
  end

  test "honors only after graduating, and a university activity only while enrolled" do
    soccer = Career.create!(name: "Soccer Team Player", kind: "University activity", pack: "Discover University", ages: %w[young_adult adult elder])
    @odessa.update!(university_status: "enrolled", school_activity: soccer, honors: true)
    assert_not @odessa.honors
    assert_equal soccer, @odessa.school_activity

    get sim_url(@odessa)
    assert_select ".stat", /University activity\s+Soccer Team Player/

    @odessa.update!(university_status: "graduated", honors: true)
    assert @odessa.honors
    assert_nil @odessa.school_activity, "only students have a university activity"

    get sim_url(@odessa)
    assert_select ".stat", /University activity\s+None\s+Only while enrolled/
  end

  test "a Sim younger than a young adult isn't at university" do
    mira = sims(:mira) # a teen
    mira.update!(university_status: "enrolled", university: "foxbury")
    assert_equal [ "not_enrolled", nil ], [ mira.university_status, mira.university ]

    get sim_url(mira)
    assert_select "h2", text: "University", count: 0
    assert_select ".stat", /After-school activity/
  end

  test "the form has the university fields, the list filters by them, and the dashboard counts students" do
    get edit_sim_section_url(@odessa, "university"), headers: { "Turbo-Frame" => "modal" }
    assert_select "select[name='sim[university_status]'] option", 3
    assert_select "select[name='sim[degree_id]'] option[value='#{degrees(:physics).id}'][data-distinguished-at='foxbury']"
    assert_select "input[type=checkbox][name='sim[honors]']"
    assert_select "select[name='sim[school_activity_id]']", 1 # the university activity; the after-school one is with the career

    @odessa.update!(university_status: "enrolled", university: "foxbury", degree: degrees(:physics))
    get sims_url, params: { university: "foxbury" }
    assert_select "tbody tr", 1
    get sims_url, params: { university: "graduated" }
    assert_select "tbody tr td", text: /Odessa/, count: 0

    get root_url
    assert_select ".bar-list li", /Physics\s*1/
  end

  test "university columns go out in an export and come back in an import" do
    @odessa.update!(university_status: "graduated", university: "britechester", degree: degrees(:drama), distinguished: true)
    rows = SaveExport.new(game_saves(:one)).send(:sim_rows)
    row = rows.find { |cells| cells.first == "Odessa" }
    assert_equal [ "Graduated", "University of Britechester", "Drama", "Yes", "No" ], %w[University School Degree Distinguished Honors].map { |heading| row[rows.first.index(heading)] }

    user = users(:one)
    save = user.game_saves.create!(name: "Fresh save")
    user.update!(current_game_save: save)
    sheet = [ [ "First name", "Age", "University", "School", "Degree", "Distinguished" ], [ "Pip", "Young adult", "Enrolled", "Foxbury Institute", "physics", "yes" ] ]
    Import.start(user, "tracker.xlsx", { "Sims" => sheet.each.with_index(1).map { |cells, number| [ number, cells ] } }).plan.save!
    pip = save.sims.find_by!(first_name: "Pip")
    assert_equal [ "enrolled", "foxbury", degrees(:physics), true ], [ pip.university_status, pip.university, pip.degree, pip.distinguished ]
  end
end
