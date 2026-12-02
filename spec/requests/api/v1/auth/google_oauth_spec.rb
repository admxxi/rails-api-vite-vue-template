require "rails_helper"

RSpec.describe "Google OAuth", type: :request do
  let(:callback_path) { "/api/v1/auth/google_oauth2/callback" }
  let(:frontend_callback) { "#{Rails.configuration.x.frontend_url}/auth/callback#" }
  let(:email) { "person@example.com" }
  let(:email_verified) { true }

  around do |example|
    OmniAuth.config.test_mode = true
    example.run
  ensure
    OmniAuth.config.mock_auth[:google_oauth2] = nil
    OmniAuth.config.test_mode = false
  end

  before do
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: "google_oauth2",
      uid: "google-123",
      info: { email: email, email_verified: email_verified }
    )
  end

  def fragment_params
    Rack::Utils.parse_query(URI(response.location).fragment)
  end

  it "creates the user and redirects to the frontend with a working token" do
    expect { get callback_path }.to change(User, :count).by(1)

    expect(response.location).to start_with(frontend_callback)

    get "/api/v1/me", headers: { "Authorization" => "Bearer #{fragment_params['token']}" }
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["email"]).to eq(email)
  end

  it "signs in the same Google account without creating another user" do
    create(:user, email: email, provider: "google_oauth2", uid: "google-123")

    expect { get callback_path }.not_to change(User, :count)
    expect(fragment_params["token"]).to be_present
  end

  it "links an existing password account when the email is verified" do
    user = create(:user, email: email)

    expect { get callback_path }.not_to change(User, :count)
    expect(user.reload).to have_attributes(provider: "google_oauth2", uid: "google-123")
  end

  context "when the email is not verified" do
    let(:email_verified) { false }

    it "does not link or create an account" do
      create(:user, email: email)

      expect { get callback_path }.not_to change(User, :count)
      expect(fragment_params).to eq("error" => "oauth_failed")
    end
  end

  it "redirects with an error when Google denies access" do
    OmniAuth.config.mock_auth[:google_oauth2] = :access_denied

    get callback_path

    expect(response.location).to start_with(frontend_callback)
    expect(fragment_params).to eq("error" => "oauth_failed")
  end

  context "when ALLOWED_EMAILS does not include the email" do
    let(:allowed_emails) { "someone-else@example.com" }

    around do |example|
      example.run
    ensure
      ENV.delete("ALLOWED_EMAILS")
    end

    it "does not create an account" do
      ENV["ALLOWED_EMAILS"] = allowed_emails

      expect { get callback_path }.not_to change(User, :count)
      expect(fragment_params).to eq("error" => "oauth_failed")
    end

    it "does not sign in an existing Google account" do
      create(:user, email: email, provider: "google_oauth2", uid: "google-123")
      ENV["ALLOWED_EMAILS"] = allowed_emails

      get callback_path

      expect(fragment_params).to eq("error" => "oauth_failed")
    end
  end
end
