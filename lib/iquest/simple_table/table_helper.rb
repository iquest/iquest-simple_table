module Iquest
  module SimpleTable
    module TableHelper
      def simple_table_for(collection, **opts)
        opts[:html] ||= {}
        opts[:html][:class] ||= ["filter-table"]
        opts[:responsive] = true unless opts.key?(:responsive)

        builder = SimpleTable::TableBuilder.new self, collection, opts

        yield builder
        builder.to_s
      end
    end
  end
end
