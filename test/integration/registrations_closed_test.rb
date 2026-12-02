require "test_helper"

# Inscriptions fermées (fermeture progressive de Ren0vate, 02/12/2026).
class RegistrationsClosedTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  fixtures :users

  test "GET du formulaire d'inscription redirige avec un message" do
    get new_user_registration_path(locale: :fr)
    assert_redirected_to root_path
    assert_not_empty flash[:alert]
  end

  test "POST d'inscription ne crée aucun compte" do
    assert_no_difference "User.count" do
      post user_registration_path(locale: :fr), params: {
        user: { email: "nouveau@example.com", password: "motdepasse123", password_confirmation: "motdepasse123" }
      }
    end
    assert_redirected_to root_path
  end

  test "l'ancienne URL /inscription ne mène pas à un formulaire" do
    get "/inscription"
    follow_redirect!
    assert_redirected_to root_path
  end

  test "inviter un email sans compte ne crée pas de compte" do
    owner = users(:freemium_user)
    property = owner.properties.create!(
      titre: "Bien", rue: "Rue de Namur", numero: "1", code_postal: "5000",
      commune: "Namur", region: "wallonie", skip_onboarding_validation: true
    )
    project = Project.create!(user: owner, property: property, nom: "P", statut: "en_cours")

    assert_no_difference "User.count" do
      assert_raises(Projects::ProjectInvitationService::InvitationError) do
        Projects::ProjectInvitationService.new.invite(
          project: project, invited_by: owner, email: "inconnu@example.com", role: ProjectMember::ROLES.first
        )
      end
    end
  end

  test "un compte existant peut toujours accéder à la modification de son profil" do
    user = users(:freemium_user)
    user.update_column(:onboarding_completed_at, 1.day.ago)
    sign_in user
    get edit_user_registration_path(locale: :fr)
    assert_response :success
  end
end
