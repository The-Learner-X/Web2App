# Web2App
Create your own native Android WebView apps using Terminal + Android — zero Android Studio or Gradle required.

<hr>

<h2> 🌐 What is Web2App? </h2>

<ul>

<li> <strong> Web2App </strong> is a lightweight, CLI-first native Android compilation pipeline built to run directly inside <strong> Termux </strong> on your Android smartphone.</li>
<li>Instead of relying on heavy IDEs, Gradle daemons, or a PC, Web2App orchestrates native Android SDK command-line tools (` <mark> <i> aapt2 </i> </mark> `, ` <mark> <i> javac </i> </mark> `, ` <mark> <i> d8 </i> </mark> `, ` <mark> <i> zipalign </i> </mark> `, and ` <mark> <i> apksigner </i> </mark> `) via modular Bash scripts to package web assets (` <mark> <i> .html </i> </mark> `, ` <mark> <i> .css </i> </mark> `, ` <mark> <i> .js </i> </mark> `) and Java `WebView` source code into signed, installable ` <mark> <i> <u> .apk </u> </i> </mark> ` files in seconds.

</ul>

<hr>

<h2> 📸 Preview:- </h2>

<p align="center">
<img src="tip.jpg" alt="instruction to use commands for compiling app and interactive mode." width="80%" height="50%" border-radius="25px"/>

<img src="intractive-mode.jpg" alt="Command to use Interactive mode" width="80%" height="50%" />

<img src="apk-compiled.jpg" alt="Command to use creating full APK." width="80%" height="50%" />

</p>

<hr>

<h2> 🌐 Using Web2App for Web-Coded Apps:- </h2>
Web2App is built for turning your <mark> web-coded app </mark> (HTML, CSS, and JavaScript) into a standalone Android APK:
<h3> 1. Prepare Your Web Code: </h3> Write or place your web project files (` <mark> ~/Web2App/web/ </mark> ` starting with ` <u><strong>index.html</strong></u>` along with your `<u><strong>CSS</strong></u>` and `<u><strong>JS</strong></u>` files).
<h3> 2. Customize & Manage: </h3> Run ` <mark> web2app </mark> ` in Termux to manage files, change the app name, or set a custom app icon.
<h3> 3. Compile to APK: </h3> Run ` <mark> ./build.sh </mark> ` — it bundles your web files into `assets/`, compiles resources and `WebView` Java code, signs the APK, and saves it to `<mark> /sdcard/Download/ </mark>`.

<hr>

<h2> Folder Structure:- </h2>

<p align="center" >
  <img src="app-folder-structure.png" alt="app-folder-structure" width="60%" height="30%" />
</p>

<hr>

<h2>setup:-</h2>
  
  <table border="3" align="center">
    <tr>
      <th> Clone Repo </th>
      <th> git clone https://github.com/The-Learner-X/Web2App.git </th>
    </tr>
    <tr>
      <th> Change Directory </th>
      <th> cd Web2App </th>
    </tr>
    <tr>
      <th> run script </th>
      <th> bash install.sh </th>
    </tr>
  </table>

<hr>

<h2>Commands to remmember:-</h2>

<table>
  <tr>
    <th>CMd</th>
    <th>To use</th>
  </tr>
  <tr>
    <th>./build.sh</th>
    <th>For Compiling full APK.</th>
  </tr>
  <tr>
    <th>web2app</th>
    <th>To enter in interactive mode</th>

  </tr>
</table>

#bash #java #html #webview #termux #linux #Mobile-Application's
