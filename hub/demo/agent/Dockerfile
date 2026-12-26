# The quick-start demo agent: no model, no credential, no network. It runs a stand-in TUI under
# `egzo agent run`, so its terminal, status and port exposures work as for any agent.
FROM docker.io/library/python:3-alpine
COPY egzo /usr/local/bin/egzo
COPY demo-tui /usr/local/bin/demo-tui
RUN chmod +x /usr/local/bin/demo-tui
ENTRYPOINT ["/usr/local/bin/egzo", "agent", "run", "--"]
CMD ["/usr/local/bin/demo-tui"]
