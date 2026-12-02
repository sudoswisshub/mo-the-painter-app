import SwiftUI

/// Details the grown-ups area shows.
enum AppInfo {
    static let supportEmail = "alice.turcanu91@gmail.com"

    /// The pages in `public/`, published with GitHub Pages from github.com/sudoswisshub/mo-the-painter.
    /// The App Store listing uses the same addresses.
    static let websiteURL = URL(string: "https://sudoswisshub.github.io/mo-the-painter/")
    static let privacyPolicyURL = URL(string: "https://sudoswisshub.github.io/mo-the-painter/privacy.html")
    static let termsURL = URL(string: "https://sudoswisshub.github.io/mo-the-painter/terms.html")
    static let supportURL = URL(string: "https://sudoswisshub.github.io/mo-the-painter/support.html")

    static var supportMailURL: URL? {
        URL(string: "mailto:\(supportEmail)?subject=Mo%20the%20Painter%20Support")
    }

    static var version: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        return "\(version) (\(build))"
    }
}

/// Apple Pencil options for iPad, set up in the grown-ups area.
enum PencilSettings {
    static let pencilOnlyKey = "ColorBuddySwift.pencilOnly"
    static let doubleTapUndoKey = "ColorBuddySwift.pencilDoubleTapUndo"

    /// Only iPads take Apple Pencil, so iPhones never show the option.
    static var isAvailable: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
    }
}

/// A grown-up can ask for a break after a set amount of coloring; 0 turns it off.
/// Stored in minutes as a Double, so a fraction of a minute works for trying it out.
enum BreakReminder {
    static let minutesKey = "ColorBuddySwift.breakMinutes"
    static let choices: [Double] = [0, 10, 15, 20, 30, 45]
    /// Time away from the app that counts as a break on its own.
    static let restSeconds: TimeInterval = 10 * 60
}

/// A footer with the artist's name and the date under pictures saved to Photos, set up in the grown-ups area.
enum PictureSignature {
    static let enabledKey = "ColorBuddySwift.signPictures"
    static let nameKey = "ColorBuddySwift.artistName"

    static var isEnabled: Bool {
        UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true
    }

    static var name: String {
        let name = (UserDefaults.standard.string(forKey: nameKey) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return String(name.prefix(40))
    }

    static func sign(_ image: UIImage, date: Date = .now) -> UIImage {
        guard isEnabled, image.size.width > 0 else { return image }
        let dateText = date.formatted(date: .long, time: .omitted)
        let text = name.isEmpty ? dateText : "\(name) · \(dateText)"

        let size = image.size
        let footer = max(28, (size.width * 0.07).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale
        format.opaque = true
        let canvas = CGSize(width: size.width, height: size.height + footer)
        let renderer = UIGraphicsImageRenderer(size: canvas, format: format)

        return renderer.image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: canvas))
            image.draw(at: .zero)

            let base = UIFont.systemFont(ofSize: footer * 0.42, weight: .semibold)
            let font = base.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: 0) } ?? base
            let paragraph = NSMutableParagraphStyle()
            paragraph.alignment = .center
            paragraph.lineBreakMode = .byTruncatingTail
            let attributes: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: UIColor(white: 0.42, alpha: 1),
                .paragraphStyle: paragraph
            ]
            // Sits a little above the footer's middle, closer to the picture it belongs to.
            let lineHeight = font.lineHeight
            let rect = CGRect(x: 16, y: size.height + (footer - lineHeight) / 2 - footer * 0.12, width: size.width - 32, height: lineHeight)
            (text as NSString).draw(in: rect, withAttributes: attributes)
        }
    }
}


/// The open-source libraries the app ships, with the license they're used under. The Apache License
/// asks for its text to go to everyone who receives the app, so the grown-ups area shows it.
enum OpenSourceNotices {
    struct Library: Identifiable {
        let name: String
        let copyright: String
        let url: String
        var id: String { name }
    }

    static let libraries = [
        Library(name: "Lottie for iOS", copyright: "Copyright 2018 Airbnb, Inc.", url: "https://github.com/airbnb/lottie-ios"),
        Library(name: "SimpleToast", copyright: "Copyright 2020 Martin Albrecht", url: "https://github.com/sanzaru/SimpleToast"),
    ]

    static let apacheLicense = #"""
Apache License Version 2.0, January 2004 https://www.apache.org/licenses/

TERMS AND CONDITIONS FOR USE, REPRODUCTION, AND DISTRIBUTION

1. Definitions.

"License" shall mean the terms and conditions for use, reproduction, and distribution as defined by Sections 1 through 9 of this document.

"Licensor" shall mean the copyright owner or entity authorized by the copyright owner that is granting the License.

"Legal Entity" shall mean the union of the acting entity and all other entities that control, are controlled by, or are under common control with that entity. For the purposes of this definition, "control" means (i) the power, direct or indirect, to cause the direction or management of such entity, whether by contract or otherwise, or (ii) ownership of fifty percent (50%) or more of the outstanding shares, or (iii) beneficial ownership of such entity.

"You" (or "Your") shall mean an individual or Legal Entity exercising permissions granted by this License.

"Source" form shall mean the preferred form for making modifications, including but not limited to software source code, documentation source, and configuration files.

"Object" form shall mean any form resulting from mechanical transformation or translation of a Source form, including but not limited to compiled object code, generated documentation, and conversions to other media types.

"Work" shall mean the work of authorship, whether in Source or Object form, made available under the License, as indicated by a copyright notice that is included in or attached to the work (an example is provided in the Appendix below).

"Derivative Works" shall mean any work, whether in Source or Object form, that is based on (or derived from) the Work and for which the editorial revisions, annotations, elaborations, or other modifications represent, as a whole, an original work of authorship. For the purposes of this License, Derivative Works shall not include works that remain separable from, or merely link (or bind by name) to the interfaces of, the Work and Derivative Works thereof.

"Contribution" shall mean any work of authorship, including the original version of the Work and any modifications or additions to that Work or Derivative Works thereof, that is intentionally submitted to Licensor for inclusion in the Work by the copyright owner or by an individual or Legal Entity authorized to submit on behalf of the copyright owner. For the purposes of this definition, "submitted" means any form of electronic, verbal, or written communication sent to the Licensor or its representatives, including but not limited to communication on electronic mailing lists, source code control systems, and issue tracking systems that are managed by, or on behalf of, the Licensor for the purpose of discussing and improving the Work, but excluding communication that is conspicuously marked or otherwise designated in writing by the copyright owner as "Not a Contribution."

"Contributor" shall mean Licensor and any individual or Legal Entity on behalf of whom a Contribution has been received by Licensor and subsequently incorporated within the Work.

2. Grant of Copyright License. Subject to the terms and conditions of this License, each Contributor hereby grants to You a perpetual, worldwide, non-exclusive, no-charge, royalty-free, irrevocable copyright license to reproduce, prepare Derivative Works of, publicly display, publicly perform, sublicense, and distribute the Work and such Derivative Works in Source or Object form.

3. Grant of Patent License. Subject to the terms and conditions of this License, each Contributor hereby grants to You a perpetual, worldwide, non-exclusive, no-charge, royalty-free, irrevocable (except as stated in this section) patent license to make, have made, use, offer to sell, sell, import, and otherwise transfer the Work, where such license applies only to those patent claims licensable by such Contributor that are necessarily infringed by their Contribution(s) alone or by combination of their Contribution(s) with the Work to which such Contribution(s) was submitted. If You institute patent litigation against any entity (including a cross-claim or counterclaim in a lawsuit) alleging that the Work or a Contribution incorporated within the Work constitutes direct or contributory patent infringement, then any patent licenses granted to You under this License for that Work shall terminate as of the date such litigation is filed.

4. Redistribution. You may reproduce and distribute copies of the Work or Derivative Works thereof in any medium, with or without modifications, and in Source or Object form, provided that You meet the following conditions:

(a) You must give any other recipients of the Work or Derivative Works a copy of this License; and

(b) You must cause any modified files to carry prominent notices stating that You changed the files; and

(c) You must retain, in the Source form of any Derivative Works that You distribute, all copyright, patent, trademark, and attribution notices from the Source form of the Work, excluding those notices that do not pertain to any part of the Derivative Works; and

(d) If the Work includes a "NOTICE" text file as part of its distribution, then any Derivative Works that You distribute must include a readable copy of the attribution notices contained within such NOTICE file, excluding those notices that do not pertain to any part of the Derivative Works, in at least one of the following places: within a NOTICE text file distributed as part of the Derivative Works; within the Source form or documentation, if provided along with the Derivative Works; or, within a display generated by the Derivative Works, if and wherever such third-party notices normally appear. The contents of the NOTICE file are for informational purposes only and do not modify the License. You may add Your own attribution notices within Derivative Works that You distribute, alongside or as an addendum to the NOTICE text from the Work, provided that such additional attribution notices cannot be construed as modifying the License.

You may add Your own copyright statement to Your modifications and may provide additional or different license terms and conditions for use, reproduction, or distribution of Your modifications, or for any such Derivative Works as a whole, provided Your use, reproduction, and distribution of the Work otherwise complies with the conditions stated in this License.

5. Submission of Contributions. Unless You explicitly state otherwise, any Contribution intentionally submitted for inclusion in the Work by You to the Licensor shall be under the terms and conditions of this License, without any additional terms or conditions. Notwithstanding the above, nothing herein shall supersede or modify the terms of any separate license agreement you may have executed with Licensor regarding such Contributions.

6. Trademarks. This License does not grant permission to use the trade names, trademarks, service marks, or product names of the Licensor, except as required for reasonable and customary use in describing the origin of the Work and reproducing the content of the NOTICE file.

7. Disclaimer of Warranty. Unless required by applicable law or agreed to in writing, Licensor provides the Work (and each Contributor provides its Contributions) on an "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied, including, without limitation, any warranties or conditions of TITLE, NON-INFRINGEMENT, MERCHANTABILITY, or FITNESS FOR A PARTICULAR PURPOSE. You are solely responsible for determining the appropriateness of using or redistributing the Work and assume any risks associated with Your exercise of permissions under this License.

8. Limitation of Liability. In no event and under no legal theory, whether in tort (including negligence), contract, or otherwise, unless required by applicable law (such as deliberate and grossly negligent acts) or agreed to in writing, shall any Contributor be liable to You for damages, including any direct, indirect, special, incidental, or consequential damages of any character arising as a result of this License or out of the use or inability to use the Work (including but not limited to damages for loss of goodwill, work stoppage, computer failure or malfunction, or any and all other commercial damages or losses), even if such Contributor has been advised of the possibility of such damages.

9. Accepting Warranty or Additional Liability. While redistributing the Work or Derivative Works thereof, You may choose to offer, and charge a fee for, acceptance of support, warranty, indemnity, or other liability obligations and/or rights consistent with this License. However, in accepting such obligations, You may act only on Your own behalf and on Your sole responsibility, not on behalf of any other Contributor, and only if You agree to indemnify, defend, and hold each Contributor harmless for any liability incurred by, or claims asserted against, such Contributor by reason of your accepting any such warranty or additional liability.

END OF TERMS AND CONDITIONS
"""#
}

/// Lists the open-source libraries and the full Apache License 2.0 text. License text stays in English.
struct OpenSourceLicensesView: View {
    var body: some View {
        List {
            Section {
                ForEach(OpenSourceNotices.libraries) { library in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: library.name).font(.headline)
                        Text(verbatim: library.copyright).font(.subheadline).foregroundStyle(.secondary)
                        Text(verbatim: "Licensed under the Apache License, Version 2.0")
                            .font(.subheadline).foregroundStyle(.secondary)
                        if let url = URL(string: library.url) {
                            Link(destination: url) { Text(verbatim: library.url) }
                                .font(.footnote)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
            Section {
                Text(verbatim: OpenSourceNotices.apacheLicense)
                    .font(.footnote)
                    .textSelection(.enabled)
            } header: {
                Text(verbatim: "Apache License, Version 2.0")
            }
        }
        .navigationTitle("Open-Source Licenses")
    }
}
