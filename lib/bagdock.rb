# frozen_string_literal: true

require_relative "bagdock/version"
require_relative "bagdock/errors"
require_relative "bagdock/oauth"
require_relative "bagdock/client"
require_relative "bagdock/resources/operator"
require_relative "bagdock/resources/marketplace"
require_relative "bagdock/resources/loyalty"

module Bagdock
  def self.new(**kwargs)
    Client.new(**kwargs)
  end
end
