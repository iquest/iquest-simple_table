module Iquest
  module SimpleTable
    module AttributeDescription
      def human_attribute_description(attribute, **options)
        parts = attribute.to_s.split(".")
        attribute = parts.pop
        namespace = parts.join("/") unless parts.empty?
        attributes_scope = "#{i18n_scope}.descriptions"

        if namespace
          defaults = lookup_ancestors.map do |klass|
            :"#{attributes_scope}.#{klass.model_name.i18n_key}/#{namespace}.#{attribute}"
          end
          defaults << :"#{attributes_scope}.#{namespace}.#{attribute}"
        else
          defaults = lookup_ancestors.map do |klass|
            :"#{attributes_scope}.#{klass.model_name.i18n_key}.#{attribute}"
          end
        end

        caller_default = options.delete(:default)
        defaults << caller_default if caller_default
        defaults << ""

        I18n.translate(defaults.shift, **options, default: defaults)
      end
    end
  end
end
