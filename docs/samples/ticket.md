h2. Overview

A merge to {{main}} takes about 9 minutes to reach staging. When two PRs merge within seconds, the newer build cancels itself and never deploys. [~accountid:5c0ffee0] found the cause in [ENG-41].

*Measured on build 4f2c91e, 531 s in total:*
||Step||Seconds||Why||
|Cancel other builds|62|Cancels every running build, newer ones too|
|Docker build|377|{{--no-cache}}: every build reinstalls all packages|
|Deploy|61|{{gcloud run services update}}|

{panel:bgColor=#fffae6}
*Hold:* do not merge to {{production}} until [~accountid:5bead123] signs off.
{panel}

h2. Tech spec

* *Order:* {{concurrency: deploy-$\{\{ github.ref_name \}\}}}. A newer push cancels an older run.
* *Build:* {{docker/build-push-action}} with {{cache-from: type=gha}}. Remove {{--no-cache}}.
** The image, tags and registry path stay the same.
* *Docs:* [GitHub Actions concurrency|https://docs.github.com/actions/using-jobs/using-concurrency]

{code:bash}
gcloud run services update web --image "$IMAGE" --region us-west1
{code}

h2. Acceptance criteria

# A merge to {{main}} is live on staging in 4 minutes or less. _Verify: the workflow run times._ (/)
# Two merges within 10 seconds: the newer commit is live. _Verify: {{/api/health}}._ (/)
# Only one system deploys each branch. {color:#bf2600}*Not yet verified.*{color} (!)

{quote}
Make it simpler and cleaner. -- the platform lead
{quote}

{noformat}
$ curl -s https://staging.example.com/api/health
{"status":"ok","commit":"4f2c91e"}
{noformat}
