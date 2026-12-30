require 'test_helper'

class MediumProvidersRegistryTest < ActiveSupport::TestCase
  class FirstProvider < MediumProviders::Provider
    def valid?
      true
    end
  end

  class SecondProvider < FirstProvider; end

  let(:registry) { Foreman::Plugin::MediumProvidersRegistry.new }

  test 'keeps the position of a provider that is registered again' do
    registry.register(FirstProvider)
    registry.register(SecondProvider)
    registry.register(FirstProvider)

    assert_equal [SecondProvider.name, FirstProvider.name], registry.providers
  end

  test 'finds the current class after it is replaced' do
    old_class = self.class.const_set(:ReloadedProvider, Class.new(FirstProvider))
    registry.register(old_class)
    self.class.send(:remove_const, :ReloadedProvider)
    new_class = self.class.const_set(:ReloadedProvider, Class.new(FirstProvider))
    registry.register(new_class)

    assert_equal 1, registry.providers.count
    assert_instance_of new_class, registry.find_provider(Object.new)
  ensure
    self.class.send(:remove_const, :ReloadedProvider)
  end

  test 'logs provider names when more than one provider is valid' do
    registry.register(FirstProvider)
    registry.register(SecondProvider)

    registry.logger.expects(:error).with do |message|
      message.include?("Valid providers: #{[SecondProvider.name, FirstProvider.name]}")
    end
    registry.find_provider(Object.new)
  end
end
