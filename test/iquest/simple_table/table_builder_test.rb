require "test_helper"

class TableBuilderTest < SimpleTableTestCase
  # --- collection types -----------------------------------------------------

  def test_renders_active_record_relation
    doc = render_table(User.order(:id)) { |t| t.column :name }

    assert_equal [["Alice"], ["Bob"]], cell_texts(doc)
    assert_equal "table_users", doc.at_css("table")["id"]
    assert_nil doc.at_css("form"), "a plain relation renders no search form"
  end

  def test_renders_association_relation
    doc = render_table(@group.users) { |t| t.column :name }

    assert_equal [["Alice"]], cell_texts(doc)
  end

  def test_renders_ransack_search_inside_form
    doc = render_table(User.ransack(name_eq: "Bob")) { |t| t.column :name }

    assert_equal [["Bob"]], cell_texts(doc)
    form = doc.at_css("form")
    assert form
    assert_equal "/users", form["action"]
    assert_equal "get", form["method"]
  end

  def test_renders_array_with_parent_and_search
    search = @group.users.ransack
    doc = render_table([@group, search]) { |t| t.column :name }

    assert_equal [["Alice"]], cell_texts(doc)
    assert_equal "/groups/#{@group.id}/users", doc.at_css("form")["action"]
  end

  def test_renders_array_with_parent_and_relation
    doc = render_table([@group, @group.users]) { |t| t.column :name }

    assert_equal [["Alice"]], cell_texts(doc)
    assert_nil doc.at_css("form")
  end

  def test_search_url_option_overrides_form_action
    doc = render_table(User.ransack, search_url: "/custom") { |t| t.column :name }

    assert_equal "/custom", doc.at_css("form")["action"]
  end

  def test_renders_paginatable_array_of_active_model_objects
    people = Kaminari.paginate_array([Person.new(id: 1, name: "Carol")])
    doc = render_table(people) { |t| t.column :name }

    assert_equal [["Carol"]], cell_texts(doc)
    assert_equal "table_people", doc.at_css("table")["id"]
    assert_equal "row_person_1", doc.at_css("tbody tr")["id"]
    assert_equal "Name", doc.at_css("thead th:nth-child(2)").text.strip
  end

  def test_renders_plain_array_without_pagination
    doc = render_table([Person.new(id: 1, name: "Carol")]) { |t| t.column :name }

    assert_equal [["Carol"]], cell_texts(doc)
    assert_equal "", doc.at_css(".totals-block").text.strip
    assert_nil doc.at_css(".paginate-block nav")
  end

  def test_renders_empty_array_when_class_is_given
    doc = render_table(Kaminari.paginate_array([]), class: Person) { |t| t.column :name }

    assert_empty doc.css("tbody tr")
    assert_equal "table_people", doc.at_css("table")["id"]
  end

  def test_rejects_empty_array_without_class
    assert_raises(TypeError) { render_table(Kaminari.paginate_array([])) { |t| t.column :name } }
  end

  def test_rejects_unsupported_collection
    assert_raises(TypeError) { render_table("users") { |t| t.column :name } }
  end

  # --- labels ---------------------------------------------------------------

  def test_label_uses_human_attribute_name
    doc = render_table(User.all) { |t| t.column :name }

    assert_equal "Full name", doc.at_css("thead th:nth-child(2)").text.strip
  end

  def test_label_of_association_attribute
    doc = render_table(User.all) { |t| t.column "group.name" }

    assert_equal "Group name", doc.at_css("thead th:nth-child(2)").xpath("text()").text.strip
  end

  def test_explicit_label
    doc = render_table(User.all) { |t| t.column :name, label: "Who" }

    assert_equal "Who", doc.at_css("thead th:nth-child(2)").text.strip
  end

  def test_label_falls_back_to_humanized_attribute
    doc = render_table(Kaminari.paginate_array([PlainRow.new("Dan")])) { |t| t.column :first_name }

    assert_equal "First name", doc.at_css("thead th:nth-child(2)").text.strip
    assert_equal [["Dan"]], cell_texts(doc)
    assert_nil doc.at_css("tbody tr")["id"], "objects without dom_id get no row id"
  end

  def test_label_includes_attribute_description
    doc = render_table(User.all) { |t| t.column :email }

    th = doc.at_css("thead th:nth-child(2)")
    assert_equal "Primary contact address", th.at_css("div.description").text
  end

  def test_association_label_includes_association_attribute_description
    doc = render_table(User.all) { |t| t.column "group.name" }

    assert_equal "Name of the group", doc.at_css("thead th:nth-child(2) div.description").text
  end

  def test_label_without_description_has_no_description_div
    doc = render_table(User.all) { |t| t.column :name }

    assert_nil doc.at_css("div.description")
  end

  def test_header_cell_class_and_data
    doc = render_table(User.all) { |t| t.column :name, class: "wide", data: {kind: "text"} }

    th = doc.at_css("thead th:nth-child(2)")
    assert_equal "wide", th["class"]
    assert_equal "text", th["data-kind"]
  end

  # --- values and formatters ------------------------------------------------

  def test_association_attribute_value
    doc = render_table(User.order(:id)) { |t| t.column "group.name" }

    assert_equal [["Admins"], [""]], cell_texts(doc)
  end

  def test_unknown_symbol_attribute_renders_empty_cell
    doc = render_table(User.where(id: @alice.id)) { |t| t.column :nonexistent }

    assert_equal [[""]], cell_texts(doc)
  end

  def test_default_formatter_localizes_dates_and_times
    doc = render_table(User.where(id: @alice.id)) do |t|
      t.column :born_on
      t.column :logged_in_at
    end

    assert_equal [["02.01.1990", "04.03.2020 05:06"]], cell_texts(doc)
  end

  def test_formatter_with_value_argument
    doc = render_table(User.order(:id)) { |t| t.column(:name) { |value| value.upcase } }

    assert_equal [["ALICE"], ["BOB"]], cell_texts(doc)
  end

  def test_formatter_with_object_and_value_arguments
    doc = render_table(User.order(:id)) { |t| t.column(:name) { |obj, value| "#{obj.id}:#{value}" } }

    assert_equal [["#{@alice.id}:Alice"], ["#{@bob.id}:Bob"]], cell_texts(doc)
  end

  def test_formatter_without_arguments
    doc = render_table(User.order(:id)) { |t| t.column(:name) { "fixed" } }

    assert_equal [["fixed"], ["fixed"]], cell_texts(doc)
  end

  def test_formatter_option
    doc = render_table(User.order(:id)) { |t| t.column :name, formatter: ->(value) { value.reverse } }

    assert_equal [["ecilA"], ["boB"]], cell_texts(doc)
  end

  def test_formatter_runs_in_view_context
    doc = render_table(User.where(id: @alice.id)) do |t|
      t.column(:name) { |obj, value| link_to(value, user_path(obj)) }
    end

    link = doc.at_css("tbody td a")
    assert_equal "Alice", link.text
    assert_equal "/users/#{@alice.id}", link["href"]
  end

  def test_cell_value_is_html_escaped
    @alice.update!(name: "<script>alert(1)</script>")
    doc = render_table(User.where(id: @alice.id)) { |t| t.column :name }

    cell = doc.css("tbody td")[1]
    assert_equal "<script>alert(1)</script>", cell.text.strip
    assert_nil cell.at_css("script")
  end

  def test_formatter_returning_plain_string_is_escaped
    doc = render_table(User.where(id: @alice.id)) { |t| t.column(:name) { |value| "<b>#{value}</b>" } }

    cell = doc.css("tbody td")[1]
    assert_equal "<b>Alice</b>", cell.text.strip
    assert_nil cell.at_css("b")
  end

  def test_formatter_returning_html_safe_string_is_not_escaped
    doc = render_table(User.where(id: @alice.id)) { |t| t.column(:name) { |value| "<b>#{value}</b>".html_safe } }

    assert_equal "Alice", doc.at_css("tbody td b").text
  end

  def test_escaped_link_markup_is_not_marked_rowlink_skip
    @alice.update!(name: '<a href="/x">x</a>')
    doc = render_table(User.where(id: @alice.id)) { |t| t.column :name }

    cell = doc.css("tbody td")[1]
    assert_nil cell.at_css("a")
    refute_includes cell["class"].to_s, "rowlink-skip"
  end

  def test_cell_with_link_is_marked_rowlink_skip
    doc = render_table(User.where(id: @alice.id)) do |t|
      t.column(:name) { |obj, value| link_to(value, user_path(obj)) }
      t.column :email
    end

    cells = doc.css("tbody tr td")
    assert_includes cells[1]["class"], "rowlink-skip"
    refute_includes cells[2]["class"].to_s, "rowlink-skip"
  end

  def test_rowlink_skip_is_set_per_cell
    doc = render_table(User.order(:id)) do |t|
      t.column(:name) { |obj, value| (obj.name == "Alice") ? link_to(value, user_path(obj)) : value }
    end

    alice_cell, bob_cell = doc.css("tbody tr").map { |tr| tr.css("td")[1] }
    assert_equal "rowlink-skip", alice_cell["class"]
    assert_equal "", bob_cell["class"]
  end

  def test_rowlink_skip_does_not_accumulate
    doc = render_table(User.order(:id)) do |t|
      t.column(:name, html: {class: "c"}) { |obj, value| link_to(value, user_path(obj)) }
    end

    assert_equal ["c rowlink-skip", "c rowlink-skip"], doc.css("tbody tr").map { |tr| tr.css("td")[1]["class"] }
  end

  def test_rowlink_skip_with_frozen_column_class
    doc = render_table(User.where(id: @alice.id)) do |t|
      t.column(:name, html: {class: "c".freeze}) { |obj, value| link_to(value, user_path(obj)) }
    end

    assert_equal "c rowlink-skip", doc.css("tbody td")[1]["class"]
  end

  def test_cell_class_from_array
    doc = render_table(User.where(id: @alice.id)) { |t| t.column :name, html: {class: %w[a b]} }

    assert_equal "a b", doc.css("tbody td")[1]["class"]
  end

  def test_cell_class_from_string
    doc = render_table(User.where(id: @alice.id)) { |t| t.column :name, html: {class: "c"} }

    assert_equal "c", doc.css("tbody td")[1]["class"]
  end

  def test_row_id_uses_dom_id
    doc = render_table(User.order(:id)) { |t| t.column :name }

    assert_equal ["row_user_#{@alice.id}", "row_user_#{@bob.id}"], doc.css("tbody tr").map { |tr| tr["id"] }
  end

  # --- actions --------------------------------------------------------------

  def test_row_actions_render_in_first_cell
    doc = render_table(User.order(:id)) do |t|
      t.column :name
      t.action { |obj| link_to("Edit", "/users/#{obj.id}/edit") }
      t.action { |obj| "##{obj.id}" }
    end

    first_cells = doc.css("tbody tr").map { |tr| tr.at_css("td") }
    assert(first_cells.all? { |td| td["class"] == "rowlink-skip" })
    assert_equal "Edit##{@alice.id}", first_cells[0].text.strip
    assert_equal "/users/#{@bob.id}/edit", first_cells[1].at_css("a")["href"]
  end

  def test_action_without_block_renders_nothing
    doc = render_table(User.where(id: @alice.id)) do |t|
      t.column :name
      t.action
    end

    assert_equal "", doc.at_css("tbody td").text.strip
  end

  def test_collection_actions_from_string_and_block
    doc = render_table(User.all) do |t|
      t.column :name
      t.collection_action '<a href="/users/new">New</a>'
      t.collection_action(nil) { '<a href="/users/export">Export</a>' }
    end

    links = doc.css("thead th.collection-actions a").map { |a| a["href"] }
    assert_equal ["/users/new", "/users/export"], links
  end

  def test_collection_action_block_without_argument
    doc = render_table(User.all) do |t|
      t.column :name
      t.collection_action { link_to("New", "/users/new") }
    end

    assert_equal "/users/new", doc.at_css("thead th.collection-actions a")["href"]
  end

  # --- builder state --------------------------------------------------------

  def test_column_stores_normalized_options
    builder = Iquest::SimpleTable::TableBuilder.new(view, User.ransack, html: {class: []})
    builder.column "group.name", search: [:group_name_cont, "group_name_eq"]
    builder.column :email, search: "email_cont", sort: false

    group = builder.columns["group.name"]
    assert_equal({"group_name_cont" => {}, "group_name_eq" => {}}, group[:search])
    assert_equal "group_name", group[:sort]
    assert_equal "", group[:html][:class]
    assert_equal Iquest::SimpleTable::TableBuilder::DEFAULT_FORMATTER, group[:formatter]

    email = builder.columns[:email]
    assert_equal({"email_cont" => {}}, email[:search])
    assert_equal false, email[:sort]
  end

  def test_new_link_is_deprecated_no_op
    builder = Iquest::SimpleTable::TableBuilder.new(view, User.all, html: {class: []})

    assert_deprecated(/new_link/, Iquest::SimpleTable.deprecator) { builder.new_link(:x) }
  end

  # --- sorting --------------------------------------------------------------

  def test_sort_links_with_search
    doc = render_table(User.ransack) do |t|
      t.column :name
      t.column "group.name"
    end

    hrefs = doc.css("thead tr.labels a.sort_link").map { |a| CGI.unescape(a["href"]) }
    assert_equal ["/users?q[s]=name asc", "/users?q[s]=group_name asc"], hrefs
  end

  def test_no_sort_links_without_search
    doc = render_table(User.all) { |t| t.column :name }

    assert_nil doc.at_css("a.sort_link")
  end

  def test_sort_disabled
    doc = render_table(User.ransack) { |t| t.column :name, sort: false }

    assert_nil doc.at_css("a.sort_link")
    assert_equal "Full name", doc.at_css("thead th:nth-child(2)").text.strip
  end

  def test_sort_by_other_attribute
    doc = render_table(User.ransack) { |t| t.column :name, sort: "email" }

    assert_equal "/users?q[s]=email asc", CGI.unescape(doc.at_css("a.sort_link")["href"])
  end

  def test_sort_with_options
    doc = render_table(User.ransack) { |t| t.column :name, sort: {email: {default_order: :desc}} }

    assert_equal "/users?q[s]=email desc", CGI.unescape(doc.at_css("a.sort_link")["href"])
  end

  def test_sort_link_marks_current_sort
    doc = render_table(User.ransack(s: "name desc")) { |t| t.column :name }

    link = doc.at_css("a.sort_link")
    assert_includes link["class"], "desc"
    assert_equal "/users?q[s]=name asc", CGI.unescape(link["href"])
  end

  # --- search inputs --------------------------------------------------------

  def test_search_row_with_buttons
    doc = render_table(User.ransack) { |t| t.column :name, search: :name_cont }

    filters = doc.at_css("tr.filters")
    assert filters
    assert_equal "Reset!", filters.at_css("a.search-reset").text
    assert_equal "?", filters.at_css("a.search-reset")["href"]
    assert_equal "Search!", filters.at_css("input.search-button[type=submit]")["value"]
  end

  def test_no_search_row_without_search
    doc = render_table(User.all) { |t| t.column :name, search: :name_cont }

    assert_nil doc.at_css("tr.filters")
    assert_nil doc.at_css("input")
  end

  def test_search_input_from_symbol
    doc = render_table(User.ransack) { |t| t.column :name, search: :name_cont }

    input = doc.at_css("tr.filters input[name='q[name_cont]']")
    assert input
    assert_nil input["placeholder"]
    assert_nil doc.at_css("tr.filters label"), "labels are disabled by default"
  end

  def test_search_inputs_from_array
    doc = render_table(User.ransack) { |t| t.column :name, search: %w[name_cont name_eq] }

    names = doc.css("tr.filters input[type=text]").map { |i| i["name"] }
    assert_equal ["q[name_cont]", "q[name_eq]"], names
  end

  def test_search_input_options_from_hash
    doc = render_table(User.ransack) do |t|
      t.column :name, search: {name_cont: {placeholder: "Find", input_html: {class: "custom", data: {role: "filter"}}}}
    end

    input = doc.at_css("tr.filters input[name='q[name_cont]']")
    assert_equal "Find", input["placeholder"]
    assert_includes input["class"], "custom"
    assert_equal "filter", input["data-role"]
  end

  def test_search_input_keeps_current_value
    doc = render_table(User.ransack(name_cont: "Al")) { |t| t.column :name, search: :name_cont }

    assert_equal "Al", doc.at_css("input[name='q[name_cont]']")["value"]
  end

  def test_column_without_search_has_empty_filter_cell
    doc = render_table(User.ransack) do |t|
      t.column :name, search: :name_cont
      t.column :email, class: "mail"
    end

    cells = doc.css("tr.filters th")
    assert_equal 3, cells.size
    assert_equal "mail", cells[2]["class"]
    assert_empty cells[2].children
  end

  # --- pagination -----------------------------------------------------------

  def test_page_entries_info_for_single_page
    doc = render_table(User.all) { |t| t.column :name }

    assert_equal "Displaying all 2 Users", doc.at_css(".totals-block").text.strip
    assert_nil doc.at_css(".paginate-block nav")
  end

  def test_per_page_and_page_params
    controller.params[:per_page] = "1"
    controller.params[:page] = "2"
    doc = render_table(User.order(:id)) { |t| t.column :name }

    assert_equal [["Bob"]], cell_texts(doc)
    assert_equal "Displaying User 2\u20132 of 2 in total", doc.at_css(".totals-block").text.strip
    assert doc.at_css(".paginate-block nav.pagination")
  end
end
