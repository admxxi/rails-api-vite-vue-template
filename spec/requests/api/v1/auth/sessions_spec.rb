require "rails_helper"

RSpec.describe "DELETE /api/v1/auth/sign_out", type: :request do
  let(:user) { create(:user) }

  it "revokes the token" do
    headers = auth_headers_for(user)

    delete "/api/v1/auth/sign_out", headers: headers
    expect(response).to have_http_status(:no_content)

    get "/api/v1/me", headers: headers
    expect(response).to have_http_status(:unauthorized)
  end
end
