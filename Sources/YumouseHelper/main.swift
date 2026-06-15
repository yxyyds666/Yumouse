import Foundation

let command = CommandLine.arguments.dropFirst().first ?? "help"

switch command {
case "apply":
    print("YumouseHelper apply is not wired yet")
    exit(2)
case "restore":
    print("YumouseHelper restore is not wired yet")
    exit(2)
default:
    print("Usage: YumouseHelper apply|restore")
    exit(0)
}
