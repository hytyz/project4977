import SwiftUI

struct HowItWorksView: View {
  var body: some View {
    List {
      Section {
        Text(
          "DoseWise turns a photo of a pharmacy label into a schedule in three steps. Everything happens on this iPhone."
        )
      }
      Section("1. Read") {
        Text(
          "Apple's Vision framework finds the text on your label and how sure it is about each line. The photo is deleted as soon as the text is read."
        )
      }
      Section("2. Fill in") {
        Text(
          "Apple's on-device language model copies the drug name, strength, dose, how often, food instructions, duration and warnings into a form. It is told to copy only what the label says and never to guess."
        )
      }
      Section("3. Check") {
        Text(
          "DoseWise then compares every value with the label text. Anything it can't find, any number that isn't on the label, how often or food instructions the label doesn't seem to state, and any line that was hard to read are highlighted. You check each highlighted field, and nothing is saved until you confirm."
        )
      }
      Section("What is stored") {
        Text(
          "Only the details you confirm, your dose history and, if you choose, the label text. Nothing is sent anywhere: DoseWise has no accounts and makes no network connections."
        )
      }
      Section("Limits") {
        Text(
          "The camera can misread small print, for example a 5 as a 6. The model can make mistakes. Always compare with your label. If automatic reading isn't available on this iPhone, you can enter the details yourself."
        )
        Text(
          "DoseWise recognises common English and French wordings for how often and food instructions, and highlights anything else for you to check. Instructions such as \"at bedtime\" don't set the dose time, so check the times before you confirm."
        )
        Text(
          "DoseWise is not medical advice. It never suggests or changes a dose, and its duplicate-ingredient warning only covers a short list of common products."
        )
      }
    }
    .navigationTitle("How this AI works")
  }
}
