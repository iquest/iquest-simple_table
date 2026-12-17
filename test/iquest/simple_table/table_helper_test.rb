require "test_helper"

class TableHelperTest < SimpleTableTestCase
  def test_helper_is_registered_on_action_controller
    assert_includes ActionController::Base._helpers.ancestors, Iquest::SimpleTable::TableHelper
  end

  def test_returns_html_safe_string
    html = view.simple_table_for(User.all) { |t| t.column :name }

    assert_predicate html, :html_safe?
  end

  def test_yields_table_builder
    yielded = nil
    view.simple_table_for(User.all) { |t| yielded = t }

    assert_instance_of Iquest::SimpleTable::TableBuilder, yielded
  end

  def test_default_table_class
    doc = render_table(User.all) { |t| t.column :name }

    assert_equal "filter-table table table-hover table-striped", doc.at_css("table")["class"]
  end

  def test_custom_table_classes
    doc = render_table(User.all, html: {class: %w[one two]}) { |t| t.column :name }

    assert_equal "one two table table-hover table-striped", doc.at_css("table")["class"]
  end

  def test_custom_table_class_as_string
    doc = render_table(User.all, html: {class: "one two"}) { |t| t.column :name }

    assert_equal "one two table table-hover table-striped", doc.at_css("table")["class"]
  end

  def test_custom_table_class_as_frozen_string
    doc = render_table(User.all, html: {class: "one".freeze}) { |t| t.column :name }

    assert_equal "one table table-hover table-striped", doc.at_css("table")["class"]
  end

  def test_wraps_table_in_responsive_div
    doc = render_table(User.all) { |t| t.column :name }

    assert doc.at_css("div.filter-table-block > div.table-responsive > table")
  end

  def test_responsive_false_omits_responsive_div
    doc = render_table(User.all, responsive: false) { |t| t.column :name }

    assert_nil doc.at_css("div.table-responsive")
    assert doc.at_css("div.filter-table-block > table")
  end
end
