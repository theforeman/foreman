require 'test_helper'

class ReportScannerRegistryTest < ActiveSupport::TestCase
  class FirstScanner; end
  class SecondScanner; end

  let(:registry) { Foreman::Plugin::ReportScannerRegistry.new }

  test 'registers a class or its name only once' do
    registry.register_report_scanner(FirstScanner)
    registry.register_report_scanner(SecondScanner)
    registry.register_report_scanner(FirstScanner.name)

    assert_equal [FirstScanner, SecondScanner], registry.report_scanners
  end

  test 'unregisters a class or its name' do
    registry.register_report_scanner(FirstScanner)
    registry.register_report_scanner(SecondScanner)
    registry.unregister_report_scanner(FirstScanner)
    registry.unregister_report_scanner(SecondScanner.name)

    assert_empty registry.report_scanners
  end

  test 'returns the current class after it is replaced' do
    old_class = self.class.const_set(:ReloadedScanner, Class.new)
    registry.register_report_scanner(old_class)
    self.class.send(:remove_const, :ReloadedScanner)
    new_class = self.class.const_set(:ReloadedScanner, Class.new)
    registry.register_report_scanner(new_class)

    assert_equal [new_class], registry.report_scanners
  ensure
    self.class.send(:remove_const, :ReloadedScanner)
  end
end
