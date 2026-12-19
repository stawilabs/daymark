// Points the button at the invitation in /join/<code>.
const code = location.pathname.match(/^\/join\/([0-9A-Za-z]+)\/?$/)?.[1];
if (code) {
  document.getElementById("open").href = `org.stawi.daymark://app/join/${code}`;
  document.getElementById("invite").hidden = false;
  document.getElementById("no-code").hidden = true;
}
