# frozen_string_literal: true

require "faraday"
require "json"
require "securerandom"
require "digest"
require "base64"
require "uri"

module Bagdock
  module OAuth
    DEFAULT_ISSUER = "https://api.bagdock.com"
    DEVICE_CODE_GRANT_TYPE = "urn:ietf:params:oauth:grant-type:device_code"

    class OAuthError < StandardError
      attr_reader :code, :status

      def initialize(message, code: "oauth_error", status: 0)
        super(message)
        @code = code
        @status = status
      end
    end

    # PKCE pair struct
    PKCEPair = Struct.new(:code_verifier, :code_challenge, keyword_init: true)

    # Token response struct
    TokenResponse = Struct.new(
      :access_token, :token_type, :expires_in,
      :refresh_token, :id_token, :scope,
      keyword_init: true
    )

    # Device authorization response struct
    DeviceAuthResponse = Struct.new(
      :device_code, :user_code, :verification_uri,
      :verification_uri_complete, :expires_in, :interval,
      keyword_init: true
    )

    class << self
      def generate_pkce
        verifier_bytes = SecureRandom.random_bytes(32)
        code_verifier = Base64.urlsafe_encode64(verifier_bytes, padding: false)
        digest = Digest::SHA256.digest(code_verifier)
        code_challenge = Base64.urlsafe_encode64(digest, padding: false)
        PKCEPair.new(code_verifier: code_verifier, code_challenge: code_challenge)
      end

      def build_authorize_url(client_id:, redirect_uri:, code_challenge:, scope: nil, state: nil, code_challenge_method: "S256", issuer: DEFAULT_ISSUER)
        base = "#{issuer.chomp("/")}/oauth2/authorize"
        params = {
          client_id: client_id,
          redirect_uri: redirect_uri,
          response_type: "code",
          code_challenge: code_challenge,
          code_challenge_method: code_challenge_method
        }
        params[:scope] = scope if scope
        params[:state] = state if state
        "#{base}?#{URI.encode_www_form(params)}"
      end

      def exchange_code(client_id:, code:, redirect_uri:, code_verifier:, client_secret: nil, issuer: DEFAULT_ISSUER)
        data = {
          grant_type: "authorization_code",
          client_id: client_id,
          code: code,
          redirect_uri: redirect_uri,
          code_verifier: code_verifier
        }
        data[:client_secret] = client_secret if client_secret
        to_token_response(post_form("#{issuer.chomp("/")}/oauth2/token", data))
      end

      def refresh_token(client_id:, refresh_token_value:, client_secret: nil, issuer: DEFAULT_ISSUER)
        data = {
          grant_type: "refresh_token",
          client_id: client_id,
          refresh_token: refresh_token_value
        }
        data[:client_secret] = client_secret if client_secret
        to_token_response(post_form("#{issuer.chomp("/")}/oauth2/token", data))
      end

      def revoke_token(token:, token_type_hint: nil, issuer: DEFAULT_ISSUER)
        data = { token: token }
        data[:token_type_hint] = token_type_hint if token_type_hint
        post_form("#{issuer.chomp("/")}/oauth2/token/revoke", data)
        nil
      end

      def introspect_token(token:, token_type_hint: nil, issuer: DEFAULT_ISSUER)
        data = { token: token }
        data[:token_type_hint] = token_type_hint if token_type_hint
        post_form("#{issuer.chomp("/")}/oauth2/token/introspect", data)
      end

      def device_authorize(client_id:, scope: nil, issuer: DEFAULT_ISSUER)
        data = { client_id: client_id }
        data[:scope] = scope if scope
        body = post_form("#{issuer.chomp("/")}/oauth2/device/authorize", data)
        DeviceAuthResponse.new(
          device_code: body["device_code"],
          user_code: body["user_code"],
          verification_uri: body["verification_uri"],
          verification_uri_complete: body["verification_uri_complete"],
          expires_in: body["expires_in"],
          interval: body["interval"]
        )
      end

      def poll_device_token(client_id:, device_code:, interval: 5, timeout: 600, client_secret: nil, issuer: DEFAULT_ISSUER)
        deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + timeout
        poll_interval = interval

        while Process.clock_gettime(Process::CLOCK_MONOTONIC) < deadline
          sleep(poll_interval)
          data = {
            grant_type: DEVICE_CODE_GRANT_TYPE,
            client_id: client_id,
            device_code: device_code
          }
          data[:client_secret] = client_secret if client_secret
          begin
            return to_token_response(post_form("#{issuer.chomp("/")}/oauth2/token", data))
          rescue OAuthError => e
            raise unless %w[authorization_pending slow_down].include?(e.code)
            poll_interval += 5 if e.code == "slow_down"
          end
        end

        raise OAuthError.new("Device authorization timed out", code: "expired_token", status: 408)
      end

      private

      def post_form(url, data)
        response = Faraday.post(url) do |req|
          req.headers["Content-Type"] = "application/x-www-form-urlencoded"
          req.body = URI.encode_www_form(data)
        end
        body = JSON.parse(response.body)
        if response.status >= 400
          raise OAuthError.new(
            body["error_description"] || body["error"] || "HTTP #{response.status}",
            code: body["error"] || "oauth_error",
            status: response.status
          )
        end
        body
      end

      def to_token_response(body)
        TokenResponse.new(
          access_token: body["access_token"],
          token_type: body["token_type"],
          expires_in: body["expires_in"],
          refresh_token: body["refresh_token"],
          id_token: body["id_token"],
          scope: body["scope"]
        )
      end
    end

    # Internal token manager for client credentials
    class TokenManager
      def initialize(client_id:, client_secret:, scopes: nil, issuer: DEFAULT_ISSUER)
        @client_id = client_id
        @client_secret = client_secret
        @scopes = scopes
        @issuer = issuer
        @access_token = nil
        @expires_at = 0
      end

      def token
        now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
        return @access_token if @access_token && now < @expires_at

        fetch_token
      end

      def invalidate
        @access_token = nil
        @expires_at = 0
      end

      private

      def fetch_token
        data = {
          grant_type: "client_credentials",
          client_id: @client_id,
          client_secret: @client_secret
        }
        data[:scope] = @scopes.join(" ") if @scopes&.any?

        response = Faraday.post("#{@issuer.chomp("/")}/oauth2/token") do |req|
          req.headers["Content-Type"] = "application/x-www-form-urlencoded"
          req.body = URI.encode_www_form(data)
        end
        body = JSON.parse(response.body)
        raise Bagdock::OAuth::OAuthError.new(body["error_description"] || "Token fetch failed", code: body["error"] || "oauth_error", status: response.status) if response.status >= 400

        @access_token = body["access_token"]
        @expires_at = Process.clock_gettime(Process::CLOCK_MONOTONIC) + body["expires_in"] - 60
        @access_token
      end
    end
  end
end
