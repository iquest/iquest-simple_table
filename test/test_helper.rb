ENV["RAILS_ENV"] ||= "test"
ENV["DATABASE_URL"] = "sqlite3::memory:"

require "rails"
require "active_record/railtie"
require "action_controller/railtie"
require "action_view/railtie"
require "kaminari"
require "ransack"
require "simple_form"

class SimpleTableTestApp < Rails::Application
  config.root = File.expand_path("..", __dir__)
  config.eager_load = false
  config.logger = Logger.new(nil)
  config.secret_key_base = "test_secret_key_base"
  config.active_support.deprecation = :stderr
  config.i18n.available_locales = [:en, :cs]
  config.i18n.default_locale = :en
end

SimpleTableTestApp.initialize!

SimpleTableTestApp.routes.draw do
  resources :groups do
    resources :users
  end
  resources :users
end

ActiveRecord::Migration.verbose = false
ActiveRecord::Schema.define do
  create_table :groups do |t|
    t.string :name
  end

  create_table :users do |t|
    t.string :name
    t.string :email
    t.date :born_on
    t.datetime :logged_in_at
    t.references :group
  end
end

# The gem must be loaded after Rails: it registers its helper on
# ActionController::Base and extends ActiveRecord::Base at load time.
require "iquest/simple_table"

class Group < ActiveRecord::Base
  has_many :users

  def self.ransackable_attributes(_auth_object = nil)
    %w[id name]
  end

  def self.ransackable_associations(_auth_object = nil)
    %w[users]
  end
end

class User < ActiveRecord::Base
  belongs_to :group, optional: true

  def self.ransackable_attributes(_auth_object = nil)
    %w[id name email born_on logged_in_at group_id]
  end

  def self.ransackable_associations(_auth_object = nil)
    %w[group]
  end
end

# Plain ActiveModel object, not backed by the database.
class Person
  include ActiveModel::Model
  include ActiveModel::Conversion
  attr_accessor :id, :name

  def persisted?
    !id.nil?
  end
end

# Object with a model name (needed by page_entries_info), but without
# human_attribute_name or dom_id support.
class PlainRow
  extend ActiveModel::Naming
  attr_reader :first_name

  def initialize(first_name)
    @first_name = first_name
  end
end

# Load the default Rails translations first, so the ones below override them.
I18n.backend.eager_load!
I18n.backend.store_translations(:en,
  activerecord: {
    attributes: {
      user: { name: "Full name", email: "E-mail" },
      group: { name: "Group name" }
    },
    descriptions: {
      user: { email: "Primary contact address" },
      group: { name: "Name of the group" }
    }
  },
  simple_table: { search: "Search!", reset: "Reset!" },
  date: { formats: { default: "%d.%m.%Y" } },
  time: { formats: { default: "%d.%m.%Y %H:%M" } })

require "minitest/autorun"
require "nokogiri"

class SimpleTableTestCase < ActionView::TestCase
  setup do
    @group = Group.create!(name: "Admins")
    @alice = User.create!(name: "Alice", email: "alice@example.com", group: @group,
                          born_on: Date.new(1990, 1, 2), logged_in_at: Time.utc(2020, 3, 4, 5, 6))
    @bob = User.create!(name: "Bob", email: "bob@example.com")
    controller.request.path_parameters[:controller] = "users"
    controller.request.path_parameters[:action] = "index"
  end

  teardown do
    User.delete_all
    Group.delete_all
  end

  # The view context, with the helper the gem registers on ActionController::Base.
  def view
    super.tap { |v| v.extend(Iquest::SimpleTable::TableHelper) }
  end

  # Renders a table with simple_table_for and returns the parsed HTML.
  def render_table(collection, **opts, &block)
    @html = view.simple_table_for(collection, **opts, &block)
    Nokogiri::HTML::DocumentFragment.parse(@html)
  end

  def cell_texts(doc)
    doc.css("tbody tr").map { |tr| tr.css("td")[1..].map { |td| td.text.strip } }
  end
end
