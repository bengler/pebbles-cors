# -*- encoding: utf-8 -*-
require File.expand_path('../lib/amedia-cors/version', __FILE__)

Gem::Specification.new do |gem|
  gem.authors       = ["Bjoerge Naess", "Lars Haugseth"]
  gem.email         = ["bjoerge@bengler.no", "lars.haugseth@amedia.no"]
  gem.description   = %q{Rack middleware for CORS handling in Amedia pebbles}
  gem.summary       = %q{Rack middleware for CORS handling in Amedia pebbles}
  gem.homepage      = ""

  gem.files         = `git ls-files`.split($\)
  gem.executables   = gem.files.grep(%r{^bin/}).map{ |f| File.basename(f) }
  gem.test_files    = gem.files.grep(%r{^(test|spec|features)/})
  gem.name          = "amedia-cors"
  gem.require_paths = ["lib"]
  gem.version       = Amedia::Cors::VERSION

  gem.add_development_dependency "rspec"
  gem.add_development_dependency "simplecov"
  gem.add_development_dependency "rack-test"
  gem.add_development_dependency "amedia-properties"

  gem.add_runtime_dependency "rack"
  gem.add_runtime_dependency "amedia-properties"
end
