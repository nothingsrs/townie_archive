require "test_helper"

class PasswordsMailerTest < ActionMailer::TestCase
  test "the reset email has a link in both versions" do
    email = PasswordsMailer.reset(users(:one))
    assert_equal [ users(:one).email_address ], email.to

    [ email.html_part, email.text_part ].each do |part|
      assert_match %r{/passwords/.+/edit}, part.body.to_s
      assert_match Site::NAME, part.body.to_s
    end
  end
end
