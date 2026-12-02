require_relative "lib/bagdock/version"

Gem::Specification.new do |s|
  s.name        = "bagdock"
  s.version     = Bagdock::VERSION
  s.summary     = "Official Bagdock API client for Ruby"
  s.description = "Ruby client for the Bagdock self-storage platform API"
  s.authors     = ["Bagdock"]
  s.email       = "engineering@bagdock.com"
  s.homepage    = "https://docs.bagdock.com/sdks/ruby"
  s.license     = "MIT"

  s.required_ruby_version = ">= 3.0"
  s.files       = Dir["lib/**/*.rb", "README.md", "LICENSE"]

  s.add_dependency "faraday", "~> 2.0"
  s.add_dependency "faraday-retry", "~> 2.0"

  s.metadata = {
    "source_code_uri"   => "https://github.com/bagdock/bagdock-ruby",
    "documentation_uri" => "https://docs.bagdock.com/sdks/ruby",
  }
end
