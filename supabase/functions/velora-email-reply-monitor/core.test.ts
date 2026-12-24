import { classifySuppression } from "./core.mjs";
const cases = [
  ["permanent address failure","bounce","Undeliverable: delivery failed","550 5.1.1 address not found","hard_bounce"],
  ["NXDOMAIN domain failure","bounce","Delivery Status Notification","domain NXDOMAIN","hard_bounce"],
  ["spam complaint","bounce","Abuse report","reported as spam","complaint"],
  ["temporary deferral","bounce","Delivery delayed","temporary failure; retry later",null],
  ["generic bounce","bounce","Delivery Status Notification","message could not be delivered",null],
  ["generic undeliverable wording without permanent diagnostic","bounce","Undeliverable","Delivery could not be completed",null],
  ["explicit unsubscribe","reply","Re: Partnership","Please unsubscribe me","unsubscribe"],
  ["explicit stop request","reply","Re: Partnership","Stop contacting me","unsubscribe"],
  ["mere disinterest","reply","Re: Partnership","Not interested at this time",null],
  ["ordinary reply","reply","Re: Partnership","Can you send more details?",null]
];
for (const [name,kind,subject,snippet,expected] of cases) {
  Deno.test("suppression classification: " + name, () => {
    const actual=classifySuppression(kind,subject,snippet);
    if(actual!==expected) throw new Error("expected "+expected+", got "+actual);
  });
}
