# frozen_string_literal: true

module Bagdock
  class Error < StandardError; end

  class AuthenticationError < Error; end

  class ApiError < Error
    attr_reader :status, :code, :request_id

    def initialize(message, status: 0, code: "unknown_error", request_id: nil)
      super(message)
      @status = status
      @code = code
      @request_id = request_id
    end

    def self.from_response(response)
      body = JSON.parse(response[:body], symbolize_names: true) rescue {}
      new(
        body[:message] || "Request failed with status #{response[:status]}",
        status: response[:status],
        code: body[:code] || "unknown_error",
        request_id: body[:request_id]
      )
    end
  end

  class RateLimitError < ApiError; end
end
