//
//  Task.swift
//  TripPlanner
//
//  Created by Mananas on 28/11/25.
//

import Foundation
import FirebaseFirestore


struct ToDoTask: Codable, Identifiable {
    @DocumentID var id: String?
    let userId: String
    let title: String
    let done: Bool
}
