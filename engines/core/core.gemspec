require_relative "lib/core/version"

Gem::Specification.new do |spec|
  spec.name        = "core"
  spec.version     = Core::VERSION
  spec.authors     = ["CentsAndSensibility"]
  spec.email       = ["dev@example.com"]
  spec.homepage    = "https://example.com/cents_and_sensibility"
  spec.summary     = "Core engine providing shared base classes and utilities"
  spec.description = "Shared functionality for the CentsAndSensibility personal finance application"

  spec.metadata["allowed_push_host"] = ""
  spec.metadata["homepage_uri"] = spec.homepage

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["{app,config,db,lib}/**/*", "MIT-LICENSE", "Rakefile", "README.md"]
  end

  spec.add_dependency "rails", ">= 8.1.2"

  spec.add_development_dependency "rspec-rails"
end
