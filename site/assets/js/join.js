// Shows the code from /join/<code> and a link that opens it in the app.
const code = location.pathname.match(/^\/join\/([0-9A-Za-z]+)\/?$/)?.[1];
if (code) {
  document.getElementById("code").textContent = code;
  document.getElementById("open").href = `org.stawi.daymark://app/join/${code}`;
  document.getElementById("invite").hidden = false;
  document.getElementById("no-code").hidden = true;
}
