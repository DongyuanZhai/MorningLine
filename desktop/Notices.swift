import Foundation
import UserNotifications

struct BriefNotice {
    let id:String, title:String, text:String
    static func make(issue:Edition,now:Date,last:String?,ui:ReaderLanguage = .zh) -> BriefNotice? {
        let day = DateFormatter.issue.string(from:now)
        guard issue.day == day, let first=issue.front, last != day,
              Calendar.current.startOfDay(for:now).addingTimeInterval(60*495) <= now else {return nil}
        let details = issue.selected.isEmpty ? "" : ui(" · \(issue.selected.count) 条 AI 选读"," · \(ui.count(issue.selected.count,"AI pick"))")
        return .init(id:"daily-\(day)", title:ui("晨线 · \(issue.items.count) 条新情报","MorningLine · \(ui.count(issue.items.count,"new item"))")+details, text:String(StoryCopy(first,language:ui).title.prefix(80)))
    }
    // Invoked only after an edition has been committed by the existing scheduled job.
    // The job holds update.lock. There is no network or model call in this process.
    static func deliver(_ files:Locations) async -> String {
        guard files.has(files.reminder),
              let issue = try? Library.read(files.history).issues.first,
              let message = make(issue:issue, now:Date(), last:try? String(contentsOf:files.notificationLog,encoding:.utf8),ui:.load(from:.standard))
        else { return "inactive" }
        let center = UNUserNotificationCenter.current()
        let permission = await center.notificationSettings().authorizationStatus
        guard permission == .authorized || permission == .provisional else {return "unauthorized"}
        let body = UNMutableNotificationContent()
        body.title = message.title
        body.body = message.text
        body.threadIdentifier = "morning-digest"
        do {
            try await center.add(UNNotificationRequest(identifier:message.id,content:body,trigger:nil))
            try Data(issue.day.utf8).write(to:files.notificationLog,options:.atomic)
            return "delivered"
        } catch {return "unavailable"}
    }
}
