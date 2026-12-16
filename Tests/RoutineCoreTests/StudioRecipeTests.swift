import XCTest
@testable import RoutineCore

final class StudioRecipeTests: XCTestCase {
    func testEverySubjectUsesSelectedStyle() {
        for subject in StudioSubject.allCases {
            for style in CharacterStyle.allCases {
                var recipe = StudioRecipe(); recipe.subject = subject; recipe.style = style
                XCTAssertTrue(recipe.portraitPrompt.contains(style.direction))
                XCTAssertTrue(recipe.actionPrompt(.dragged).contains("held in the air throughout"))
                XCTAssertFalse(recipe.actionPrompt(.dragged).contains("gentle recovery"))
                for action in CharacterAction.allCases {
                    XCTAssertTrue(recipe.actionPrompt(action).contains(style.direction))
                    XCTAssertTrue(recipe.actionPrompt(action).contains(action.direction))
                }
            }
        }
    }
    func testAnimalPromptsDoNotRequireAPhotoOrHumanClothes() {
        var recipe = StudioRecipe()
        for subject in [StudioSubject.cat, .dog] {
            recipe.subject = subject; recipe.outfit = .smart
            for style in CharacterStyle.allCases {
                recipe.style = style
                XCTAssertFalse(recipe.portraitPrompt.contains("person"))
            }
            XCTAssertFalse(recipe.portraitPrompt.contains("reference photo"))
            XCTAssertFalse(recipe.portraitPrompt.contains(recipe.outfit.direction))
            XCTAssertTrue(recipe.actionPrompt(.work).contains("never a human"))
        }
    }
    func testHumanIdentityAndActivityAccessories() {
        let recipe = StudioRecipe()
        XCTAssertTrue(recipe.portraitPrompt.contains("Preserve recognizable facial structure"))
        XCTAssertTrue(recipe.portraitPrompt.contains("No earphones or headphones"))
        XCTAssertTrue(recipe.actionPrompt(.sleep).contains("No earbuds or headphones"))
        XCTAssertTrue(recipe.actionPrompt(.exercise).contains("white wireless earbuds"))
        XCTAssertTrue(recipe.actionPrompt(.work).contains("over-ear headphones"))
        XCTAssertFalse(recipe.actionPrompt(.idle).contains("headphones"))
        XCTAssertFalse(recipe.actionPrompt(.water).contains("earbuds"))
    }
    func testSavedRecipeRetainsSelectedSubjectAndStyle() throws {
        var recipe = StudioRecipe(); recipe.subject = .dog; recipe.style = .plush
        recipe.details = "Black ears and a cream belly"; recipe.seed = 123
        let restored = try JSONDecoder().decode(StudioRecipe.self, from: JSONEncoder().encode(recipe))
        XCTAssertEqual(restored, recipe)
    }
}
