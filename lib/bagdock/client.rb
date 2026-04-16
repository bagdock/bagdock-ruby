# frozen_string_literal: true

require "faraday"
require "faraday/retry"
require "json"

module Bagdock
  class Client
    BASE_URL = "https://api.bagdock.com/api/v1"

    attr_reader :operator, :marketplace, :loyalty

    MAX_RETRY_CAP = 5

    def initialize(api_key: nil, access_token: nil, client_id: nil, client_secret: nil, scopes: nil, base_url: BASE_URL, timeout: 30, max_retries: 3)
      resolved_key = api_key || ENV["BAGDOCK_API_KEY"]

      if resolved_key
        @auth_mode = :api_key
        @static_token = resolved_key
        @token_manager = nil
      elsif access_token
        @auth_mode = :access_token
        @static_token = access_token
        @token_manager = nil
      elsif client_id && client_secret
        @auth_mode = :client_credentials
        @static_token = nil
        @token_manager = OAuth::TokenManager.new(
          client_id: client_id,
          client_secret: client_secret,
          scopes: scopes
        )
      else
        raise AuthenticationError, "Provide one of: api_key, access_token, or client_id + client_secret"
      end

      @base_url = base_url
      @max_retries = [max_retries, MAX_RETRY_CAP].min

      @conn = Faraday.new(url: base_url) do |f|
        f.request :json
        f.request :retry, max: @max_retries, retry_statuses: [429, 500, 502, 503, 504]
        f.response :raise_error
        f.headers["Authorization"] = "Bearer #{resolve_token}"
        f.headers["User-Agent"] = "bagdock-ruby/#{VERSION}"
        f.options.timeout = timeout
      end

      @operator = Resources::Operator.new(@conn)
      @marketplace = Resources::Marketplace.new(@conn)
      @loyalty = Resources::Loyalty.new(@conn)
    end

    def request(method, path, body: nil, params: nil)
      @conn.headers["Authorization"] = "Bearer #{resolve_token}" if @auth_mode == :client_credentials
      response = @conn.run_request(method, path, body&.to_json, nil) do |req|
        req.params.update(params) if params
      end
      return nil if response.status == 204

      JSON.parse(response.body, symbolize_names: true)
    rescue Faraday::ClientError => e
      if e.response && e.response[:status] == 401 && @token_manager
        @token_manager.invalidate
        @conn.headers["Authorization"] = "Bearer #{resolve_token}"
        response = @conn.run_request(method, path, body&.to_json, nil) do |req|
          req.params.update(params) if params
        end
        return nil if response.status == 204
        return JSON.parse(response.body, symbolize_names: true)
      end
      raise ApiError.from_response(e.response)
    end

    private

    def resolve_token
      return @static_token if @static_token

      @token_manager.token
    end
  end
end
