# frozen_string_literal: true

module Bagdock
  module Resources
    class Marketplace
      def initialize(conn)
        @conn = conn
      end

      def search(**params)
        response = @conn.get("/marketplace/search", params)
        JSON.parse(response.body, symbolize_names: true)
      end

      def get_listing(id)
        response = @conn.get("/marketplace/listings/#{id}")
        JSON.parse(response.body, symbolize_names: true)
      end

      def create_rental(data)
        response = @conn.post("/marketplace/rentals", data.to_json)
        JSON.parse(response.body, symbolize_names: true)
      end

      def get_rental(id)
        response = @conn.get("/marketplace/rentals/#{id}")
        JSON.parse(response.body, symbolize_names: true)
      end
    end
  end
end
