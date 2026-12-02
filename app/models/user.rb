class User < ApplicationRecord
  include Devise::JWT::RevocationStrategies::JTIMatcher

  devise :database_authenticatable, :registerable, :validatable, :omniauthable,
         :jwt_authenticatable, jwt_revocation_strategy: self,
                               omniauth_providers: %i[google_oauth2]

  validate :email_must_be_allowed, on: :create

  # ALLOWED_EMAILS (comma separated) limits who can sign up and log in. Blank means everyone.
  def self.email_allowed?(email)
    allowed = ENV["ALLOWED_EMAILS"].to_s.split(",").map { |e| e.strip.downcase }.reject(&:blank?)
    allowed.empty? || allowed.include?(email.to_s.strip.downcase)
  end

  # Finds the user for an OmniAuth payload, creating one on first sign-in.
  # An existing password account is only linked when the provider vouches for the email.
  def self.from_omniauth(auth)
    user = find_by(provider: auth.provider, uid: auth.uid)
    return (user if user.active_for_authentication?) if user
    return unless auth.info.email_verified
    return unless email_allowed?(auth.info.email)

    user = find_or_initialize_by(email: auth.info.email.downcase)
    return if user.provider.present?

    user.provider = auth.provider
    user.uid = auth.uid
    user.password = Devise.friendly_token if user.new_record?
    user if user.save
  end

  # Devise checks this on every authentication (password sign in and JWT), so removing an
  # email from the list also locks out accounts that already exist.
  def active_for_authentication?
    super && self.class.email_allowed?(email)
  end

  private

  def email_must_be_allowed
    errors.add(:email, "is not allowed") unless self.class.email_allowed?(email)
  end
end
