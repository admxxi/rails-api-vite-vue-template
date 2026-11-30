require "rails_helper"

RSpec.describe "GET /api/v1/me", type: :request do
  let(:user) { create(:user) }

  it "returns the current user" do
    get "/api/v1/me", headers: auth_headers_for(user)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["email"]).to eq(user.email)
  end

  it "returns 401 without a token" do
    get "/api/v1/me"

    expect(response).to have_http_status(:unauthorized)
  end
end
