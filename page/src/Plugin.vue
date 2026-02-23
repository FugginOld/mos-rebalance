<template>
  <div>
    <h2>MergerFS Rebalance</h2>
    <button @click="run">Run Rebalance</button>
    <pre>{{ logs }}</pre>
  </div>
</template>

<script>
export default {
  data() {
    return { logs: "" };
  },
  methods: {
    async run() {
      await fetch("/mos/plugins/executefunction", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          plugin: "mergerfs_rebalance",
          function: "rebalance"
        })
      });

      setInterval(this.updateLogs, 2000);
    },
    async updateLogs() {
      const res = await fetch("/mos/plugins/executefunction", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          plugin: "mergerfs_rebalance",
          function: "logs"
        })
      });
      this.logs = await res.text();
    }
  }
};
</script>
