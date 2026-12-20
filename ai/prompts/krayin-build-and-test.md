Build a sales CRM site of Krayin CRM with the test data and its default accounts in a sites folder and prove it with its first webship-js feature.

The launch command below is for Claude Code, the default; the text between the triple quotes can be given to another AI CLI as it is.

```
claude --permission-mode bypassPermissions """
Build the CRM site named <name> from the release <2.2.8|2.X.Y> with the test data and its default accounts in this sites folder and test it with webship-js
# ~/workspace/<dev|test|sandboxes|demos> · https://<name>.ddev.site · container-based (DDEV by default)
# the builder deletes a project of the same name first: stop if <name> is a site somebody still needs
# a project of type laravel (PHP 8.3, nginx, MariaDB, each container capped at 1 GB, about 700 MB in use, the release with its packages about 500 MB): check free -g and df -h / first, build one site at a time
# nothing on the host: PHP, Composer and the database run in their containers; only the open-source release, no account anywhere; mail only to the project's mail catcher
# a feature to write or a run to read: the book Automated Functional Testing Recipes first (its README.md, then the matching chapter), from .claude/automated-functional-testing-recipes/ in the project, ~/.claude/automated-functional-testing-recipes/ or https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes

1. bash cmd-krayin-project.sh <name> --krayin-version <2.2.8|2.X.Y> --install --add-users
   (the release, its installer, the made-up organizations, persons, products and leads, the accounts administrator, manager and sales)
2. bash cmd-tools-krayin-artisan.sh <name>
   tell me the release, the address and the accounts it lists
3. bash cmd-tools-testing.sh <name>
   webship-js, the step pack, the users registry and tests/features/site.feature
4. bash cmd-tools-testing.sh <name> --dry-run --path tests/features/site.feature
5. bash cmd-tools-testing.sh <name> --run --path tests/features/site.feature

If a command fails, show the line that failed and stop. Do not retry with other flags.
When the feature is green: the address, the release, how many scenarios and steps passed.
Then ask me whether to keep the site or remove it with: bash cmd-tools-remove.sh <name>
"""
```
