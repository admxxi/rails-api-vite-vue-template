require "vcr"

VCR.configure do |config|
  config.cassette_library_dir = "spec/cassettes"
  config.hook_into :webmock
  config.ignore_localhost = true
  config.filter_sensitive_data("<AUTHORIZATION>") { |i| i.request.headers["Authorization"]&.first }
end
