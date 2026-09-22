source "https://rubygems.org"

ruby "3.3.11"

# Core
gem "rails", "~> 8.1.3"
gem "pg", "~> 1.1"
gem "puma", ">= 5.0"

# Authentication & Authorization
gem "devise", "~> 4.9"
gem "pundit", "~> 2.3"

# Background jobs
gem "sidekiq", "~> 7.3"

# PDF generation (pure Ruby — no system dependency on wkhtmltopdf)
gem "prawn", "~> 2.5"
gem "prawn-table", "~> 0.2"

# HTTP client for Go diff service
gem "faraday", "~> 2.14"

# Assets
gem "propshaft"
gem "importmap-rails"

# Utilities
gem "bootsnap", require: false
gem "tzinfo-data", platforms: %i[ windows jruby ]

group :development, :test do
  gem "debug", platforms: %i[ mri windows ]
  gem "rspec-rails", "~> 7.0"
  gem "factory_bot_rails", "~> 6.4"
  gem "faker", "~> 3.3"
  gem "shoulda-matchers", "~> 6.2"
end

group :development do
  gem "web-console"
  gem "rack-mini-profiler"
end

group :test do
  gem "capybara"
  gem "selenium-webdriver"
  gem "webmock", "~> 3.23"
  gem "vcr", "~> 6.2"
  gem "database_cleaner-active_record", "~> 2.1"
end
