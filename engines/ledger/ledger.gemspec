require_relative "lib/ledger/version"

Gem::Specification.new do |spec|
  spec.name        = "ledger"
  spec.version     = Ledger::VERSION
  spec.authors     = ["CentsAndSensibility"]
  spec.email       = ["dev@example.com"]
  spec.homepage    = "https://example.com/cents_and_sensibility"
  spec.summary     = "Double-entry bookkeeping engine for personal finance"
  spec.description = "Complete double-entry bookkeeping system with accounts, journals, and entries"

  spec.metadata["allowed_push_host"] = ""
  spec.metadata["homepage_uri"] = spec.homepage

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["{app,config,db,lib}/**/*", "MIT-LICENSE", "Rakefile", "README.md"]
  end

  spec.add_dependency "rails", ">= 8.1.2"
  spec.add_dependency "core"

  spec.add_development_dependency "rspec-rails"
end
