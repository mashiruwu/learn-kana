import Foundation

struct KanaCharacter: Identifiable, Hashable {
    let id = UUID()
    let kana: String
    let romaji: String
}

struct KanaData {
    static let basicHiragana: [KanaCharacter] = [
        KanaCharacter(kana: "あ", romaji: "a"), KanaCharacter(kana: "い", romaji: "i"), KanaCharacter(kana: "う", romaji: "u"), KanaCharacter(kana: "え", romaji: "e"), KanaCharacter(kana: "お", romaji: "o"),
        KanaCharacter(kana: "か", romaji: "ka"), KanaCharacter(kana: "き", romaji: "ki"), KanaCharacter(kana: "く", romaji: "ku"), KanaCharacter(kana: "け", romaji: "ke"), KanaCharacter(kana: "こ", romaji: "ko"),
        KanaCharacter(kana: "さ", romaji: "sa"), KanaCharacter(kana: "し", romaji: "shi"), KanaCharacter(kana: "す", romaji: "su"), KanaCharacter(kana: "せ", romaji: "se"), KanaCharacter(kana: "そ", romaji: "so"),
        KanaCharacter(kana: "た", romaji: "ta"), KanaCharacter(kana: "ち", romaji: "chi"), KanaCharacter(kana: "つ", romaji: "tsu"), KanaCharacter(kana: "て", romaji: "te"), KanaCharacter(kana: "と", romaji: "to"),
        KanaCharacter(kana: "な", romaji: "na"), KanaCharacter(kana: "に", romaji: "ni"), KanaCharacter(kana: "ぬ", romaji: "nu"), KanaCharacter(kana: "ね", romaji: "ne"), KanaCharacter(kana: "の", romaji: "no"),
        KanaCharacter(kana: "は", romaji: "ha"), KanaCharacter(kana: "ひ", romaji: "hi"), KanaCharacter(kana: "ふ", romaji: "fu"), KanaCharacter(kana: "へ", romaji: "he"), KanaCharacter(kana: "ほ", romaji: "ho"),
        KanaCharacter(kana: "ま", romaji: "ma"), KanaCharacter(kana: "み", romaji: "mi"), KanaCharacter(kana: "む", romaji: "mu"), KanaCharacter(kana: "め", romaji: "me"), KanaCharacter(kana: "も", romaji: "mo"),
        KanaCharacter(kana: "や", romaji: "ya"), KanaCharacter(kana: "ゆ", romaji: "yu"), KanaCharacter(kana: "よ", romaji: "yo"),
        KanaCharacter(kana: "ら", romaji: "ra"), KanaCharacter(kana: "り", romaji: "ri"), KanaCharacter(kana: "る", romaji: "ru"), KanaCharacter(kana: "れ", romaji: "re"), KanaCharacter(kana: "ろ", romaji: "ro"),
        KanaCharacter(kana: "わ", romaji: "wa"), KanaCharacter(kana: "を", romaji: "wo"), KanaCharacter(kana: "ん", romaji: "n")
    ]
    
    static let basicKatakana: [KanaCharacter] = [
        KanaCharacter(kana: "ア", romaji: "a"), KanaCharacter(kana: "イ", romaji: "i"), KanaCharacter(kana: "ウ", romaji: "u"), KanaCharacter(kana: "エ", romaji: "e"), KanaCharacter(kana: "オ", romaji: "o"),
        KanaCharacter(kana: "カ", romaji: "ka"), KanaCharacter(kana: "キ", romaji: "ki"), KanaCharacter(kana: "ク", romaji: "ku"), KanaCharacter(kana: "ケ", romaji: "ke"), KanaCharacter(kana: "コ", romaji: "ko"),
        KanaCharacter(kana: "サ", romaji: "sa"), KanaCharacter(kana: "シ", romaji: "shi"), KanaCharacter(kana: "ス", romaji: "su"), KanaCharacter(kana: "セ", romaji: "se"), KanaCharacter(kana: "ソ", romaji: "so"),
        KanaCharacter(kana: "タ", romaji: "ta"), KanaCharacter(kana: "チ", romaji: "chi"), KanaCharacter(kana: "ツ", romaji: "tsu"), KanaCharacter(kana: "テ", romaji: "te"), KanaCharacter(kana: "ト", romaji: "to"),
        KanaCharacter(kana: "ナ", romaji: "na"), KanaCharacter(kana: "ニ", romaji: "ni"), KanaCharacter(kana: "ヌ", romaji: "nu"), KanaCharacter(kana: "ネ", romaji: "ne"), KanaCharacter(kana: "ノ", romaji: "no"),
        KanaCharacter(kana: "ハ", romaji: "ha"), KanaCharacter(kana: "ヒ", romaji: "hi"), KanaCharacter(kana: "フ", romaji: "fu"), KanaCharacter(kana: "ヘ", romaji: "he"), KanaCharacter(kana: "ホ", romaji: "ho"),
        KanaCharacter(kana: "マ", romaji: "ma"), KanaCharacter(kana: "ミ", romaji: "mi"), KanaCharacter(kana: "ム", romaji: "mu"), KanaCharacter(kana: "メ", romaji: "me"), KanaCharacter(kana: "モ", romaji: "mo"),
        KanaCharacter(kana: "ヤ", romaji: "ya"), KanaCharacter(kana: "ユ", romaji: "yu"), KanaCharacter(kana: "ヨ", romaji: "yo"),
        KanaCharacter(kana: "ラ", romaji: "ra"), KanaCharacter(kana: "リ", romaji: "ri"), KanaCharacter(kana: "ル", romaji: "ru"), KanaCharacter(kana: "レ", romaji: "re"), KanaCharacter(kana: "ロ", romaji: "ro"),
        KanaCharacter(kana: "ワ", romaji: "wa"), KanaCharacter(kana: "ヲ", romaji: "wo"), KanaCharacter(kana: "ン", romaji: "n")
    ]
    
    static var allBasicKana: [KanaCharacter] {
        return basicHiragana + basicKatakana
    }
}
