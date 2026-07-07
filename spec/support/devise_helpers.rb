# spec/support/devise_helpers.rb
# Makes Devise sign_in / sign_out available in request and system specs.
# Rails 8 dropped Action Mailer by default; we don't need :confirmable.
module DeviseRequestSpecHelpers
  include Warden::Test::Helpers

  def self.included(base)
    base.before(:each) { Warden.test_mode! }
    base.after(:each)  { Warden.test_reset! }
  end

  def sign_in(resource)
    login_as(resource, scope: warden_scope(resource))
  end

  def sign_out(resource)
    logout(warden_scope(resource))
  end

  private

  def warden_scope(resource)
    resource.class.name.underscore.to_sym
  end
end

RSpec.configure do |config|
  config.include DeviseRequestSpecHelpers, type: :request
  config.include DeviseRequestSpecHelpers, type: :system
end
