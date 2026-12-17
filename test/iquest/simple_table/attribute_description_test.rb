require "test_helper"

class AttributeDescriptionTest < Minitest::Test
  def test_active_record_is_extended
    assert_respond_to User, :human_attribute_description
  end

  def test_returns_translated_description
    assert_equal "Primary contact address", User.human_attribute_description(:email)
  end

  def test_accepts_string_attribute
    assert_equal "Primary contact address", User.human_attribute_description("email")
  end

  def test_returns_empty_string_when_translation_is_missing
    assert_equal "", User.human_attribute_description(:name)
  end

  def test_uses_model_specific_scope
    assert_equal "Name of the group", Group.human_attribute_description(:name)
  end

  def test_namespaced_attribute_uses_model_and_namespace_key
    I18n.backend.store_translations(:en, activerecord: {descriptions: {"user/group": {name: "Group the user belongs to"}}})

    assert_equal "Group the user belongs to", User.human_attribute_description("group.name")
  end

  def test_namespaced_attribute_falls_back_to_namespace_key
    I18n.backend.store_translations(:en, activerecord: {descriptions: {profile: {bio: "Profile bio"}}})

    assert_equal "Profile bio", User.human_attribute_description("profile.bio")
  end

  def test_returns_caller_default_when_translation_is_missing
    assert_equal "Fallback", User.human_attribute_description(:nickname, default: "Fallback")
  end

  def test_nil_default_returns_empty_string
    assert_equal "", User.human_attribute_description(:nickname, default: nil)
  end

  def test_respects_locale_option
    I18n.backend.store_translations(:cs, activerecord: {descriptions: {user: {email: "Kontaktni adresa"}}})

    assert_equal "Kontaktni adresa", User.human_attribute_description(:email, locale: :cs)
  end
end
