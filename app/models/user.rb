class User < ApplicationRecord
  include Devise::JWT::RevocationStrategies::JTIMatcher

  devise :database_authenticatable, :registerable, :validatable, :omniauthable,
         :jwt_authenticatable, jwt_revocation_strategy: self,
                               omniauth_providers: %i[google_oauth2]

  # Finds the user for an OmniAuth payload, creating one on first sign-in.
  # An existing password account is only linked when the provider vouches for the email.
  def self.from_omniauth(auth)
    user = find_by(provider: auth.provider, uid: auth.uid)
    return user if user
    return unless auth.info.email_verified

    user = find_or_initialize_by(email: auth.info.email.downcase)
    return if user.provider.present?

    user.provider = auth.provider
    user.uid = auth.uid
    user.password = Devise.friendly_token if user.new_record?
    user if user.save
  end
end
