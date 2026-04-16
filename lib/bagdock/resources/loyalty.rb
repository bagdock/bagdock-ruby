# frozen_string_literal: true

module Bagdock
  module Resources
    class Loyalty
      def initialize(conn)
        @conn = conn
      end

      def create_member(data)
        response = @conn.post("/loyalty/members", data.to_json)
        JSON.parse(response.body, symbolize_names: true)
      end

      def get_member(id)
        response = @conn.get("/loyalty/members/#{id}")
        JSON.parse(response.body, symbolize_names: true)
      end

      def award_points(data)
        response = @conn.post("/loyalty/points/award", data.to_json)
        JSON.parse(response.body, symbolize_names: true)
      end

      def list_rewards(**params)
        response = @conn.get("/loyalty/rewards", params)
        JSON.parse(response.body, symbolize_names: true)
      end
    end
  end
end
