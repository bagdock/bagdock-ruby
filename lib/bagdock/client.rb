# frozen_string_literal: true

require "faraday"
require "faraday/retry"
require "json"

module Bagdock
  class Client
    BASE_URL = "https://api.bagdock.com/api/v1"

    attr_reader :operator, :marketplace, :loyalty

    def initialize(api_key: ENV["BAGDOCK_API_KEY"], base_url: BASE_URL, timeout: 30, max_retries: 2)
      raise AuthenticationError, "Missing API key" if api_key.nil? || api_key.empty?

      @conn = Faraday.new(url: base_url) do |f|
        f.request :json
        f.request :retry, max: max_retries, retry_statuses: [429, 500, 502, 503, 504]
        f.response :raise_error
        f.headers["Authorization"] = "Bearer #{api_key}"
        f.headers["User-Agent"] = "bagdock-ruby/#{VERSION}"
        f.options.timeout = timeout
      end

      @operator = Resources::Operator.new(@conn)
      @marketplace = Resources::Marketplace.new(@conn)
      @loyalty = Resources::Loyalty.new(@conn)
    end

    def request(method, path, body: nil, params: nil)
      response = @conn.run_request(method, path, body&.to_json, nil) do |req|
        req.params.update(params) if params
      end
      return nil if response.status == 204

      JSON.parse(response.body, symbolize_names: true)
    rescue Faraday::ClientError => e
      raise ApiError.from_response(e.response)
    end
  end
end
