require 'spec_helper'
require "rack/test"
require "amedia-cors"
require "ostruct"

describe Amedia::Cors do
  include Rack::Test::Methods

  describe "Request handling" do

    let(:protected_data) {
      '{"chunky": "bacon"}'
    }

    it 'Identifies a request with "Origin" header' do
      app = lambda do |env|
        [200, {}, protected_data]
      end

      request = Rack::MockRequest.env_for "http://server-domain.dev/some/resource",
                                          'HTTP_ORIGIN' => "http://client-domain.com"

      Amedia::Publication.should_receive(:find_by_domain).with('client-domain.com').once.and_return(true)

      _, headers, body = Amedia::Cors.new(app).call(request)

      headers['Access-Control-Allow-Origin'].should eq "http://client-domain.com"
      headers['Vary'].should eq 'Origin'
      
      body.should eq protected_data
    end

    it 'Ignores requests without "Origin" header and just moves along' do

      app = lambda do |env|
        [200, {}, protected_data]
      end

      request = Rack::MockRequest.env_for("http://host-domain.dev/some/resource")

      Amedia::Cors.new(app).call(request)

      _, headers, body = Amedia::Cors.new(app).call(request)
      headers.should_not include 'Access-Control-Allow-Origin'
      body.should eq protected_data
    end

    it 'Ignores requests with "Origin" header with empty string' do

      app = lambda do |env|
        [200, {}, protected_data]
      end

      request = Rack::MockRequest.env_for 'http://host-domain.dev/some/resource',
                                          'HTTP_ORIGIN' => ''

      Amedia::Cors.new(app).call(request)

      _, headers, body = Amedia::Cors.new(app).call(request)
      headers.should_not include 'Access-Control-Allow-Origin'
      body.should eq protected_data
    end

    it 'Ignores requests with invalid "Origin" header' do

      app = lambda do |env|
        [200, {}, protected_data]
      end

      request = Rack::MockRequest.env_for 'http://host-domain.dev/some/resource',
                                          'HTTP_ORIGIN' => 'mhtml://'

      Amedia::Cors.new(app).call(request)

      _, headers, body = Amedia::Cors.new(app).call(request)
      headers.should_not include 'Access-Control-Allow-Origin'
      body.should eq protected_data
    end

    it 'Will not trust an origin if Gaia does not return a publication' do

      app = lambda do |env|
        [200, {}, protected_data]
      end

      request = Rack::MockRequest.env_for "http://server-domain.dev/some/resource",
                                            'HTTP_ORIGIN' => "http://client-domain.com"

      Amedia::Publication.should_receive(:find_by_domain).with('client-domain.com').once.and_return(nil)

      _, headers, body = Amedia::Cors.new(app).call(request)

      headers.should_not include 'Access-Control-Allow-Origin'
      headers.should_not include 'Access-Control-Allow-Credentials'
      headers.should_not include 'Access-Control-Max-Age'
      headers.should_not include 'Access-Control-Allow-Methods'
      headers.should_not include 'Access-Control-Allow-Headers'

      # This is expected. The browser will protect the data for us
      body.should eq protected_data
    end

    it 'Handles a preflight request' do

      app = lambda do |env|
        [200, {}, protected_data]
      end

      request_method = "PUT"
      request_headers = "X-Some-Header"
      request = Rack::MockRequest.env_for "http://server-domain.dev/some/resource",
                                          :method => "OPTIONS",
                                          'HTTP_ORIGIN' => "http://client-domain.com",
                                          'HTTP_ACCESS_CONTROL_REQUEST_METHOD' => request_method,
                                          'HTTP_ACCESS_CONTROL_REQUEST_HEADERS' => request_headers

      # Will not call the app on preflighted requests (as it would most likely give 404 anyways)
      app.should_not_receive :call

      Amedia::Publication.should_receive(:find_by_domain).with('client-domain.com').once.and_return(true)

      _, headers, body = Amedia::Cors.new(app).call(request)

      headers['Access-Control-Allow-Credentials'].should be_truthy
      headers.should include 'Access-Control-Max-Age'
      headers['Access-Control-Allow-Methods'].should eq request_method
      headers['Vary'].should eq 'Origin'
      headers['Access-Control-Allow-Headers'].should eq request_headers
      body.should be_empty
    end

    it 'It will not redirect the request to the app if its a preflight from a denied origin' do

      app = lambda do |env|
        [200, {}, protected_data]
      end

      request_method = "DELETE"
      request_headers = "X-Some-Header"
      request = Rack::MockRequest.env_for "http://server-domain.dev/some/resource",
                                          :method => "OPTIONS",
                                          'HTTP_ORIGIN' => "http://disallowed-domain.com",
                                          'HTTP_ACCESS_CONTROL_REQUEST_METHOD' => request_method,
                                          'HTTP_ACCESS_CONTROL_REQUEST_HEADERS' => request_headers

      app.should_not_receive :call

      Amedia::Publication.should_receive(:find_by_domain).with('disallowed-domain.com').once.and_return(nil)

      _, headers, body = Amedia::Cors.new(app).call(request)

      headers.should_not include 'Access-Control-Allow-Origin'
      headers.should_not include 'Access-Control-Allow-Credentials'
      headers.should_not include 'Access-Control-Max-Age'
      headers.should_not include 'Access-Control-Allow-Methods'
      headers.should_not include 'Access-Control-Allow-Headers'
      body.should be_empty
    end

    describe 'optional block for checking whether an origin is trusted by a domain' do
      it 'allows if the block returns true' do

        request = Rack::MockRequest.env_for "http://server-domain.dev/some/resource",
                                            'HTTP_ORIGIN' => "http://client-domain.com"

        app = lambda do |env|
          [200, {}, protected_data]
        end

        m = Amedia::Cors.new(app) do
          true
        end

        _, headers, body = m.call(request)
        headers['Access-Control-Allow-Origin'].should eq "http://client-domain.com"
        body.should eq protected_data
      end

      it 'disallows if the block returns false' do

        request = Rack::MockRequest.env_for "http://server-domain.dev/some/resource",
                                            'HTTP_ORIGIN' => "http://client-domain.com"

        app = lambda do |env|
          [200, {}, protected_data]
        end

        m = Amedia::Cors.new(app) do
          false
        end

        _, headers, _ = m.call(request)
        headers.should_not include 'Access-Control-Allow-Origin'
        headers.should_not include 'Access-Control-Allow-Credentials'
        headers.should_not include 'Access-Control-Max-Age'
        headers.should_not include 'Access-Control-Allow-Methods'
        headers.should_not include 'Access-Control-Allow-Headers'
      end

      it 'disallows if the block returns a value' do

        request = Rack::MockRequest.env_for "http://server-domain.dev/some/resource",
                                            'HTTP_ORIGIN' => "http://client-domain.com"

        app = lambda do |env|
          [200, {}, protected_data]
        end

        m = Amedia::Cors.new(app) do
          []
        end

        _, headers, _ = m.call(request)
        headers.should_not include 'Access-Control-Allow-Credentials'
        headers.should_not include 'Access-Control-Max-Age'
        headers.should_not include 'Access-Control-Allow-Methods'
        headers.should_not include 'Access-Control-Allow-Headers'
      end

    end
    it 'always allows request from localhost' do

      request = Rack::MockRequest.env_for "http://server-domain.dev/some/resource",
                                          'HTTP_ORIGIN' => "http://localhost:8080" # port doesn't matter

      app = lambda do |env|
        [200, {}, protected_data]
      end

      m = Amedia::Cors.new(app) do
        ['client-domain.com']
      end

      status, headers, body = m.call(request)
      headers['Access-Control-Allow-Origin'].should eq "http://localhost:8080"
      body.should eq protected_data
    end

  end
end
