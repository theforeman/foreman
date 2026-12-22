namespace :review do
  desc 'Review changed Ruby and Rake code (optional: [--all], [--last-commit], or [BASE,HEAD])'
  task :ruby, [:mode_or_base, :head] do |_task, args| # rubocop:disable Rails/RakeEnvironment -- The checker only reads Git and source files.
    script = File.expand_path('../../script/lint/review_ruby_changes.rb', __dir__)
    ruby script, *args.to_a, :verbose => false
  end
end
