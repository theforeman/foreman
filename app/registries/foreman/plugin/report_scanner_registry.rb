module Foreman
  class Plugin
    class ReportScannerRegistry
      def initialize
        @report_scanners = []
      end

      def report_scanners
        @report_scanners.map(&:constantize)
      end

      # Accepts a class or its name. Only the name is kept, so that code reloading can replace the class.
      def register_report_scanner(scanner)
        @report_scanners |= [scanner.to_s]
      end

      def unregister_report_scanner(scanner)
        @report_scanners -= [scanner.to_s]
      end
    end
  end
end
