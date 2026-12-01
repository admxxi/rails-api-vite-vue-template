require "rails_helper"

RSpec.describe User, type: :model do
  subject { build(:user) }

  it { is_expected.to validate_presence_of(:email) }
  it { is_expected.to validate_uniqueness_of(:email).case_insensitive }

  describe "ALLOWED_EMAILS" do
    around do |example|
      ENV["ALLOWED_EMAILS"] = " Ana@example.com, bob@example.com "
      example.run
    ensure
      ENV.delete("ALLOWED_EMAILS")
    end

    it "accepts listed emails regardless of case and spacing" do
      expect(build(:user, email: "ana@example.com")).to be_valid
      expect(User.email_allowed?("BOB@example.com")).to be(true)
    end

    it "rejects sign up with an email that is not listed" do
      user = build(:user, email: "eve@example.com")

      expect(user).not_to be_valid
      expect(user.errors[:email]).to include("is not allowed")
    end

    it "deactivates existing accounts that are no longer listed" do
      user = create(:user, email: "ana@example.com")
      ENV["ALLOWED_EMAILS"] = "bob@example.com"

      expect(user.active_for_authentication?).to be(false)
    end

    it "allows everyone when blank" do
      ENV["ALLOWED_EMAILS"] = ""

      expect(build(:user, email: "eve@example.com")).to be_valid
    end
  end
end
