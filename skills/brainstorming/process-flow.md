## Process Flow

```dot
digraph brainstorming {
    "Classify: spike / bounded / architectural" [shape=diamond];
    "Present question + probe (2-3 sentences)" [shape=box];
    "Ask clarifying questions (bounded)" [shape=box];
    "Real architecture/algorithm/data-model choices\nor partner requests Codex? (bounded)" [shape=diamond];
    "Codex approach gate (one-shot); fold into\nshort design (no escalation)" [shape=box];
    "Present short design in chat" [shape=box];
    "Human approves?" [shape=diamond];
    "Investigate; report recommendation" [shape=doublecircle];
    "Implement via normal workflow (no plan doc)" [shape=doublecircle];
    "Explore project context" [shape=box];
    "Ask clarifying questions" [shape=box];
    "Real architecture/algorithm/data-model choices\nor partner requests Codex?" [shape=diamond];
    "Codex approach gate (one-shot)\n(Claude Code; degrade if absent)" [shape=box];
    "Propose 2-3 approaches" [shape=box];
    "Present design sections" [shape=box];
    "User approves whole design?" [shape=diamond];
    "Write design doc" [shape=box];
    "Spec self-review\n(fix inline)" [shape=box];
    "Codex spec gate\n(Claude Code; degrade if absent)" [shape=box];
    "Spec differs from the design,\nor a finding is theirs?" [shape=diamond];
    "User reviews spec?" [shape=diamond];
    "Invoke writing-plans skill" [shape=doublecircle];
    "Hidden complexity? Upgrade path" [shape=box];

    "Classify: spike / bounded / architectural" -> "Present question + probe (2-3 sentences)" [label="spike"];
    "Classify: spike / bounded / architectural" -> "Ask clarifying questions (bounded)" [label="bounded"];
    "Classify: spike / bounded / architectural" -> "Explore project context" [label="architectural"];
    "Present question + probe (2-3 sentences)" -> "Human approves?";
    "Ask clarifying questions (bounded)" -> "Real architecture/algorithm/data-model choices\nor partner requests Codex? (bounded)";
    "Real architecture/algorithm/data-model choices\nor partner requests Codex? (bounded)" -> "Codex approach gate (one-shot); fold into\nshort design (no escalation)" [label="yes"];
    "Real architecture/algorithm/data-model choices\nor partner requests Codex? (bounded)" -> "Present short design in chat" [label="no - trivial"];
    "Codex approach gate (one-shot); fold into\nshort design (no escalation)" -> "Present short design in chat";
    "Present short design in chat" -> "Human approves?";
    "Human approves?" -> "Investigate; report recommendation" [label="spike: yes"];
    "Human approves?" -> "Implement via normal workflow (no plan doc)" [label="bounded: yes"];
    "Hidden complexity? Upgrade path" -> "Classify: spike / bounded / architectural";
    "Explore project context" -> "Ask clarifying questions";
    "Ask clarifying questions" -> "Real architecture/algorithm/data-model choices\nor partner requests Codex?";
    "Real architecture/algorithm/data-model choices\nor partner requests Codex?" -> "Codex approach gate (one-shot)\n(Claude Code; degrade if absent)" [label="yes"];
    "Real architecture/algorithm/data-model choices\nor partner requests Codex?" -> "Propose 2-3 approaches" [label="no - trivial"];
    "Codex approach gate (one-shot)\n(Claude Code; degrade if absent)" -> "Propose 2-3 approaches";
    "Propose 2-3 approaches" -> "Present design sections";
    "Present design sections" -> "User approves whole design?";
    "User approves whole design?" -> "Present design sections" [label="no, revise"];
    "User approves whole design?" -> "Write design doc" [label="yes"];
    "Write design doc" -> "Spec self-review\n(fix inline)";
    "Spec self-review\n(fix inline)" -> "Codex spec gate\n(Claude Code; degrade if absent)";
    "Codex spec gate\n(Claude Code; degrade if absent)" -> "Spec differs from the design,\nor a finding is theirs?";
    "Spec differs from the design,\nor a finding is theirs?" -> "User reviews spec?" [label="yes"];
    "Spec differs from the design,\nor a finding is theirs?" -> "Invoke writing-plans skill" [label="no"];
    "User reviews spec?" -> "Write design doc" [label="changes requested"];
    "User reviews spec?" -> "Invoke writing-plans skill" [label="approved"];
}
```
