module RubyChangeReview
  module ApiAuthorization
    CONTROLLER_PATHS = ['app/controllers/api/', 'app/controllers/concerns/api/'].freeze
    LOOKUP_METHODS = [:action_permission, :resource_scope, :find_resource, :parent_scope, :parent_permission].freeze
    FINDERS = [:find, :find_by, :find_by!].freeze

    module_function

    def applies_to?(path)
      path.start_with?(*CONTROLLER_PATHS)
    end

    def finding(node)
      case node.type
      when :DEFN
        name = node.children.first
        if LOOKUP_METHODS.include?(name)
          Finding.new(:message => "Change to #{name}. Verify the operation permission and target scope.",
            :include_deletions => true)
        end
      when :CALL, :QCALL
        receiver, method, arguments = node.children
        lookup_finding(receiver, method, arguments)
      when :FCALL, :VCALL
        method, arguments = node.children
        lookup_finding(nil, method, arguments)
      end
    end

    def lookup_finding(receiver, method, arguments)
      if method == :unscoped
        return Finding.new(:message => 'Unscoped lookup. Verify the target is authorized before use.')
      end
      return unless FINDERS.include?(method) && direct_receiver?(receiver)

      if RubyChangeReview.nodes(arguments).any? { |node| node.type == :VCALL && node.children.first == :params }
        Finding.new(:message => 'Direct lookup with request parameters. Verify the operation permission constrains the target.')
      end
    end

    def direct_receiver?(receiver)
      receiver.nil? || [:CONST, :COLON2, :COLON3].include?(receiver.type) ||
        (receiver.type == :VCALL && receiver.children.first == :resource_class)
    end
  end
end
