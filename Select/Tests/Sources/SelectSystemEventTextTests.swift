//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Foundation
import Testing

final class SelectSystemEventTextTests {
    init() {
        Bundle.overrideLocalizations = ["ru"]
    }
    
    isolated deinit {
        Bundle.overrideLocalizations = nil
    }
    
    @Test("The events of a group are told without the gender of the person, and about a group rather than a room")
    func groupEvents() {
        let texts = [L10n.stateEventRoomJoin("Ирина Белова"): "Ирина Белова теперь в группе",
                     L10n.stateEventRoomLeave("Анна Смирнова"): "Анна Смирнова больше не в группе",
                     L10n.stateEventRoomJoinByYou: "Вы теперь в группе",
                     L10n.stateEventRoomNameChanged("Ольга", "Ужины в центре"): "Новое название: Ужины в центре",
                     L10n.stateEventRoomNameRemoved("Ольга"): "Название группы удалено",
                     L10n.stateEventRoomAvatarChanged("Ольга"): "Новая обложка группы",
                     L10n.stateEventRoomRemove("Ольга", "Олег"): "Ольга исключает из группы: Олег",
                     L10n.stateEventDisplayNameChangedFrom("@anna:select.test", "Аня", "Анна"): "Аня теперь Анна"]
        for (upstream, expected) in texts {
            #expect(SelectSystemEventText.localized(upstream, isDM: false) == expected)
        }
    }
    
    @Test("The reason of a removal is in the reader's language")
    func removalReason() {
        let upstream = L10n.stateEventRoomRemoveWithReason("Ольга", "Олег", "[rules]")
        
        #expect(SelectSystemEventText.localized(upstream, isDM: false) == "Ольга исключает из группы: Олег. \(SL10n.screenSelectManagementRemoveReason)")
    }
    
    @Test("A direct chat isn't a group, and an unknown event keeps its text")
    func untouchedTexts() {
        let join = L10n.stateEventRoomJoin("Анна")
        
        #expect(SelectSystemEventText.localized(join, isDM: true) == join)
        #expect(SelectSystemEventText.localized("Что-то новое", isDM: false) == "Что-то новое")
    }
}
