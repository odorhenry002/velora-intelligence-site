import { assertEquals, assertRejects, assertStringIncludes } from "jsr:@std/assert@1";
import { extractCvText } from "./pdf-extraction.ts";

function makePdf(pageTexts: string[]): Uint8Array {
  const objects: string[] = [
    "<< /Type /Catalog /Pages 2 0 R >>",
    "<< /Type /Pages /Kids [" + pageTexts.map((_,i)=> (4+i*2)+" 0 R").join(" ") + "] /Count " + pageTexts.length + " >>",
    "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>"
  ];
  pageTexts.forEach((text,i)=>{
    const page=4+i*2, content=page+1;
    const stream=text ? "BT /F1 12 Tf 50 750 Td ("+text.replace(/[()\\]/g," ")+") Tj ET" : "";
    objects.push("<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Resources << /Font << /F1 3 0 R >> >> /Contents "+content+" 0 R >>");
    objects.push("<< /Length "+stream.length+" >>\nstream\n"+stream+"\nendstream");
  });
  let pdf="%PDF-1.4\n"; const offsets=[0];
  objects.forEach((o,i)=>{offsets.push(pdf.length);pdf+=(i+1)+" 0 obj\n"+o+"\nendobj\n";});
  const xref=pdf.length;
  pdf+="xref\n0 "+(objects.length+1)+"\n0000000000 65535 f \n";
  offsets.slice(1).forEach(o=>pdf+=String(o).padStart(10,"0")+" 00000 n \n");
  pdf+="trailer\n<< /Size "+(objects.length+1)+" /Root 1 0 R >>\nstartxref\n"+xref+"\n%%EOF";
  return new TextEncoder().encode(pdf);
}

Deno.test("extracts selectable text from a valid PDF",async()=>{
  const bytes=Uint8Array.from(atob("JVBERi0xLjMKJZOMi54gUmVwb3J0TGFiIEdlbmVyYXRlZCBQREYgZG9jdW1lbnQgKG9wZW5zb3VyY2UpCjEgMCBvYmoKPDwKL0YxIDIgMCBSCj4+CmVuZG9iagoyIDAgb2JqCjw8Ci9CYXNlRm9udCAvSGVsdmV0aWNhIC9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nIC9OYW1lIC9GMSAvU3VidHlwZSAvVHlwZTEgL1R5cGUgL0ZvbnQKPj4KZW5kb2JqCjMgMCBvYmoKPDwKL0NvbnRlbnRzIDcgMCBSIC9NZWRpYUJveCBbIDAgMCA1OTUuMjc1NiA4NDEuODg5OCBdIC9QYXJlbnQgNiAwIFIgL1Jlc291cmNlcyA8PAovRm9udCAxIDAgUiAvUHJvY1NldCBbIC9QREYgL1RleHQgL0ltYWdlQiAvSW1hZ2VDIC9JbWFnZUkgXQo+PiAvUm90YXRlIDAgL1RyYW5zIDw8Cgo+PiAKICAvVHlwZSAvUGFnZQo+PgplbmRvYmoKNCAwIG9iago8PAovUGFnZU1vZGUgL1VzZU5vbmUgL1BhZ2VzIDYgMCBSIC9UeXBlIC9DYXRhbG9nCj4+CmVuZG9iago1IDAgb2JqCjw8Ci9BdXRob3IgKGFub255bW91cykgL0NyZWF0aW9uRGF0ZSAoRDoyMDI2MTIyMzE2NDIwMyswMCcwMCcpIC9DcmVhdG9yIChhbm9ueW1vdXMpIC9LZXl3b3JkcyAoKSAvTW9kRGF0ZSAoRDoyMDI2MTIyMzE2NDIwMyswMCcwMCcpIC9Qcm9kdWNlciAoUmVwb3J0TGFiIFBERiBMaWJyYXJ5IC0gXChvcGVuc291cmNlXCkpIAogIC9TdWJqZWN0ICh1bnNwZWNpZmllZCkgL1RpdGxlICh1bnRpdGxlZCkgL1RyYXBwZWQgL0ZhbHNlCj4+CmVuZG9iago2IDAgb2JqCjw8Ci9Db3VudCAxIC9LaWRzIFsgMyAwIFIgXSAvVHlwZSAvUGFnZXMKPj4KZW5kb2JqCjcgMCBvYmoKPDwKL0xlbmd0aCA0ODMKPj4Kc3RyZWFtCjEgMCAwIDEgMCAwIGNtICBCVCAvRjEgMTIgVGYgMTQuNCBUTCBFVApCVCAvRjEgMTIgVGYgMTQuNCBUTCBFVApCVCAxIDAgMCAxIDUwIDc1MCBUbSAoSGVucnkgQmFyb3NvbnJhIHByb2Zlc3Npb25hbCBwcm9maWxlIGFuZCB0ZWFjaGluZyB3b3JrIGhpc3RvcnkuIEhlbnJ5IEJhcm9zb25yYSBwcm9mZXNzaW9uYWwgcHJvZmlsZSBhbmQgdGVhY2hpbmcgd29yayBoaXN0b3J5LiBIZW5yeSBCYXJvc29ucmEgcHJvZmVzc2lvbmFsIHByb2ZpbGUgYW5kIHRlYWNoaW5nIHdvcmsg aGlzdG9yeS4gSGVucnkgQmFyb3NvbnJhIHByb2Zlc3Npb25hbCBwcm9maWxlIGFuZCB0ZWFjaGluZyB3b3JrIGhpc3RvcnkuIEhlbnJ5IEJhcm9zb25yYSBwcm9mZXNzaW9uYWwgcHJvZmlsZSBhbmQgdGVhY2hpbmcgd29yayBoaXN0b3J5LiBIZW5yeSBCYXJvc29ucmEgcHJvZmVzc2lvbmFsIHByb2ZpbGUgYW5kIHRlYWNoaW5nIHdvcmsgaGlzdG9yeS4gKSBUaiBUKiBFVAogCmVuZHN0cmVhbQplbmRvYmoKeHJlZgowIDggCjAwMDAwMDAwMDAgNjU1MzUgZiAKMDAwMDAwMDA2MSAwMDAwMCBuIAowMDAwMDAwMDkyIDAwMDAwIG4gCjAwMDAwMDAxOTkgMDAwMDAgbiAKMDAwMDAwMDQwMiAwMDAwMCBuIAowMDAwMDAwNDcwIDAwMDAwIG4gCjAwMDAwMDA3MzEgMDAwMDAgbiAKMDAwMDAwMDc5MCAwMDAwMCBuIAp0cmFpbGVyCjw8Ci9JRApbPDY2YTVhOWU1NDI2MDk2MmNmY2JkNTViZTE1ZDExMmZkPjw2NmE1YTllNTQyNjA5NjJjZmNiZDU1YmUxNWQxMTJmZD5dCiUgUmVwb3J0TGFiIGdlbmVyYXRlZCBQREYgZG9jdW1lbnQgLS0gZGlnZXN0IChvcGVuc291cmNlKQoKL0luZm8gNSAwIFIKL1Jvb3QgNCAwIFIKL1NpemUgOAo+PgpzdGFydHhyZWYKMTMyMwolJUVPRgo="),c=>c.charCodeAt(0));
  const result=await extractCvText(new Blob([bytes],{type:"application/pdf"}));
  assertEquals(result.pages,1);
  assertStringIncludes(result.text,"Henry Barosonra");
});
Deno.test("rejects malformed PDF bytes",async()=>{await assertRejects(()=>extractCvText(new Blob(["not a PDF"])));});
Deno.test("rejects scanned or image-only PDFs",async()=>{await assertRejects(()=>extractCvText(new Blob([makePdf([""])])),Error,"OCR/manual review");});
Deno.test("rejects PDFs over 20 pages",async()=>{await assertRejects(()=>extractCvText(new Blob([makePdf(Array.from({length:21},()=>"Page content"))])),Error,"20-page");});
Deno.test("rejects oversized CVs before parsing",async()=>{await assertRejects(()=>extractCvText(new Blob([new Uint8Array(8*1024*1024+1)])),Error,"8 MB");});
