require 'rspec'
require 'simplecov'
require "amedia/properties"

SimpleCov.add_filter 'spec'
SimpleCov.add_filter 'config'
SimpleCov.start

RSpec.configure do |c|
  c.mock_with :rspec
  c.around(:each) do |example|
    #clear_cookies if respond_to?(:clear_cookies)
    example.run
  end
end
