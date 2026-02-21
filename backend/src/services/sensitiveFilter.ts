const SENSITIVE_WORDS = [
  "赌博",
  "毒品",
  "诈骗",
  "约炮",
  "裸聊",
  "刷单",
  "枪支"
];

function escapeRegExp(input: string): string {
  return input.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

export interface SensitiveFilterResult {
  masked: string;
  hits: string[];
  hasSensitive: boolean;
}

export function filterSensitive(text: string): SensitiveFilterResult {
  let masked = text ?? "";
  const hits: string[] = [];

  for (const word of SENSITIVE_WORDS) {
    const reg = new RegExp(escapeRegExp(word), "gi");
    if (reg.test(masked)) {
      hits.push(word);
      masked = masked.replace(reg, "*".repeat(word.length));
    }
  }

  return {
    masked,
    hits,
    hasSensitive: hits.length > 0
  };
}
