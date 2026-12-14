group :development do
  gem 'maruku', '~> 0.7'

  # for generating i18n files
  gem 'gettext', '>= 3.2.1', '< 4.0.0', :require => false

  # for generating foreign key migrations
  gem 'immigrant', '~> 0.1'

  # debugging and REPL tools
  gem 'byebug'
  gem 'pry'
  gem 'pry-rails'
  gem 'pry-doc'
  gem 'pry-stack_explorer'
  gem 'pry-remote' # will not work when running via foreman

  gem 'rainbow', '>= 2.2.1'

  gem 'bullet', '>= 6.1.0'
  gem "parallel_tests"
  # TODO: https://projects.theforeman.org/issues/38419
  gem 'spring', '4.2.1'
  gem 'benchmark-ips', '>= 2.8.2'
  gem 'foreman'
  gem 'bootsnap', '< 1.27', :require => false # TODO: drop when Ruby 3.1 is the new minimal version
  gem 'graphiql-rails', '~> 1.7'
end
