open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Locales_tag_cases

let v =
  Author.table "locales" "tag-cases" ~stamp
    {
      comment =
        "Which language of definitions/tables/locales/registry.ml a language \
         tag names (BCP 47). A resource, a job and a person's computer each \
         state a language as a tag, and a tag may say more than the language: \
         `de-CH` is the German of Switzerland. Whatever looks a tag up in the \
         registry reads it so, for whatever it looks it up. A tag's subtags \
         are what its hyphens part, and the case of its letters says nothing. \
         The language is the one whose `code` is the first subtag, but `nb` \
         and `nn`, the two ways Norwegian is written, are `no`. A tag whose \
         first subtag is no code of the registry names none of its languages: \
         no other code is taken for one, and no tag is mended. \
         `traditionalChinese` says whether a tag names Chinese in traditional \
         characters. It does where its script is `Hant`; and where it states \
         no script and its region is `TW`, `HK` or `MO`. Its script is the \
         first subtag of four letters, and its region the first of two \
         letters, of those after the language and before any subtag of one \
         character. What has one name or one form for all Chinese has no use \
         for it. The language is what is looked up, and no more: whoever shows \
         a tag or passes it on does so as it was stated.";
      cases =
        [
          {
            why = "a language's code is a tag, and names it";
            tag = "de";
            language = Some "de";
            traditional_chinese = false;
          };
          {
            why =
              "a tag that says more, here a country, names the language it \
               begins with";
            tag = "de-CH";
            language = Some "de";
            traditional_chinese = false;
          };
          {
            why =
              "a computer set to the English of the United States states this \
               one";
            tag = "en-US";
            language = Some "en";
            traditional_chinese = false;
          };
          {
            why = "the case of its letters says nothing";
            tag = "PT-br";
            language = Some "pt";
            traditional_chinese = false;
          };
          {
            why = "the code the registry has for Norwegian";
            tag = "no";
            language = Some "no";
            traditional_chinese = false;
          };
          {
            why = "Norwegian Bokmål is Norwegian";
            tag = "nb";
            language = Some "no";
            traditional_chinese = false;
          };
          {
            why =
              "and is so with its country, as a computer in Norway states it";
            tag = "nb-NO";
            language = Some "no";
            traditional_chinese = false;
          };
          {
            why = "Norwegian Nynorsk is Norwegian too";
            tag = "nn-NO";
            language = Some "no";
            traditional_chinese = false;
          };
          {
            why = "Chinese that says no more is in no traditional characters";
            tag = "zh";
            language = Some "zh";
            traditional_chinese = false;
          };
          {
            why = "nor is that of a country that writes the simplified ones";
            tag = "zh-CN";
            language = Some "zh";
            traditional_chinese = false;
          };
          {
            why = "Taiwan writes Chinese in traditional characters";
            tag = "zh-TW";
            language = Some "zh";
            traditional_chinese = true;
          };
          {
            why = "so does Hong Kong";
            tag = "zh-HK";
            language = Some "zh";
            traditional_chinese = true;
          };
          {
            why = "and so does Macao";
            tag = "zh-MO";
            language = Some "zh";
            traditional_chinese = true;
          };
          {
            why =
              "a tag that states the traditional characters needs no country";
            tag = "zh-Hant";
            language = Some "zh";
            traditional_chinese = true;
          };
          {
            why = "the characters it states count, and not its country's";
            tag = "zh-Hans-TW";
            language = Some "zh";
            traditional_chinese = false;
          };
          {
            why = "so they do the other way round";
            tag = "zh-Hant-CN";
            language = Some "zh";
            traditional_chinese = true;
          };
          {
            why =
              "the case of its letters says nothing of its characters or its \
               country either";
            tag = "ZH-hk";
            language = Some "zh";
            traditional_chinese = true;
          };
          {
            why = "a subtag between the language and the country hides neither";
            tag = "zh-yue-HK";
            language = Some "zh";
            traditional_chinese = true;
          };
          {
            why =
              "what follows a subtag of one character is private, or an \
               extension's, and is not read";
            tag = "zh-CN-x-hant";
            language = Some "zh";
            traditional_chinese = false;
          };
          {
            why = "traditional characters are said of Chinese alone";
            tag = "ja-Hant";
            language = Some "ja";
            traditional_chinese = false;
          };
          {
            why = "a language the registry does not have";
            tag = "cy-GB";
            language = None;
            traditional_chinese = false;
          };
          {
            why =
              "a code of three letters is none of the registry's, though it \
               means German";
            tag = "deu";
            language = None;
            traditional_chinese = false;
          };
          {
            why = "nor is a code that was given up, here that of Hebrew";
            tag = "iw";
            language = None;
            traditional_chinese = false;
          };
          {
            why = "a tag that says the language is not known names none";
            tag = "und";
            language = None;
            traditional_chinese = false;
          };
          {
            why =
              "an underscore parts no subtags, so this is one subtag, and no \
               code";
            tag = "en_US";
            language = None;
            traditional_chinese = false;
          };
          {
            why = "nothing at all names no language";
            tag = "";
            language = None;
            traditional_chinese = false;
          };
        ];
    }
