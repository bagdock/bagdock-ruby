# frozen_string_literal: true

module Bagdock
  module Resources
    class Operator
      def initialize(conn)
        @conn = conn
      end

      %i[facilities contacts companies listings tenancies units invoices payments subscriptions orders products tickets].each do |resource|
        path = "/operator/#{resource.to_s.tr('_', '-')}"

        define_method(resource) do
          CrudResource.new(@conn, path)
        end
      end
    end

    class CrudResource
      def initialize(conn, base_path)
        @conn = conn
        @base = base_path
      end

      def list(**params)
        response = @conn.get(@base, params)
        JSON.parse(response.body, symbolize_names: true)
      end

      def get(id)
        response = @conn.get("#{@base}/#{id}")
        JSON.parse(response.body, symbolize_names: true)
      end

      def create(data)
        response = @conn.post(@base, data.to_json)
        JSON.parse(response.body, symbolize_names: true)
      end

      def update(id, data)
        response = @conn.patch("#{@base}/#{id}", data.to_json)
        JSON.parse(response.body, symbolize_names: true)
      end

      def delete(id)
        @conn.delete("#{@base}/#{id}")
        nil
      end
    end
  end
end
