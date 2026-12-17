require "iquest/simple_table/version"
require "iquest/simple_table/table_builder"
require "iquest/simple_table/table_helper"
require "iquest/simple_table/attribute_description"

module Iquest
  module SimpleTable
    include TableHelper

    def self.deprecator
      @deprecator ||= ActiveSupport::Deprecation.new("1.0", "iquest-simple_table")
    end
  end
end

ActionController::Base.helper Iquest::SimpleTable::TableHelper
ActiveRecord::Base.extend Iquest::SimpleTable::AttributeDescription
