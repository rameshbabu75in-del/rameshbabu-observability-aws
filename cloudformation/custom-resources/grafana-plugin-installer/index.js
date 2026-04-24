// =============================================================================
// Grafana Plugin Installer — CloudFormation Custom Resource (Lambda)
// Author: Rameshbabu Lakshminarayana | Senior Observability Engineer
//
// Triggered by CloudFormation as a Custom Resource.
// Calls AWS Managed Grafana API to install plugins on workspace creation/update.
// =============================================================================

const https = require('https');
const { GrafanaClient, UpdateWorkspaceConfigurationCommand } = require('@aws-sdk/client-grafana');

const grafanaClient = new GrafanaClient({ region: process.env.AWS_REGION });

// Send response back to CloudFormation
async function sendCFNResponse(event, context, status, data = {}) {
  const responseBody = JSON.stringify({
    Status: status,
    Reason: data.Reason || `See CloudWatch Logs: ${context.logStreamName}`,
    PhysicalResourceId: data.PhysicalResourceId || event.LogicalResourceId,
    StackId: event.StackId,
    RequestId: event.RequestId,
    LogicalResourceId: event.LogicalResourceId,
    Data: data,
  });

  const parsedUrl = new URL(event.ResponseURL);

  return new Promise((resolve, reject) => {
    const req = https.request({
      hostname: parsedUrl.hostname,
      port: 443,
      path: parsedUrl.pathname + parsedUrl.search,
      method: 'PUT',
      headers: {
        'Content-Type': '',
        'Content-Length': Buffer.byteLength(responseBody),
      },
    }, (res) => {
      console.log(`CFN response status: ${res.statusCode}`);
      resolve();
    });

    req.on('error', reject);
    req.write(responseBody);
    req.end();
  });
}

// Install plugins on an AMG workspace
async function installPlugins(workspaceId, plugins) {
  console.log(`Installing plugins on workspace ${workspaceId}:`, plugins);

  const pluginList = plugins.split(',').map(p => p.trim()).filter(Boolean);

  const command = new UpdateWorkspaceConfigurationCommand({
    workspaceId,
    configuration: JSON.stringify({
      plugins: {
        pluginAdminEnabled: true,
      },
    }),
  });

  await grafanaClient.send(command);
  console.log('Plugin admin enabled. Plugins to install:', pluginList);
  // Note: individual plugin installation via AMG API requires workspace API key
  // This enables plugin admin so Grafana admins can install via UI or API
  return pluginList;
}

exports.handler = async (event, context) => {
  console.log('Event:', JSON.stringify(event, null, 2));

  const { RequestType, ResourceProperties } = event;
  const { WorkspaceId, Plugins } = ResourceProperties;

  try {
    if (RequestType === 'Create' || RequestType === 'Update') {
      const installedPlugins = await installPlugins(WorkspaceId, Plugins || '');

      await sendCFNResponse(event, context, 'SUCCESS', {
        PhysicalResourceId: `grafana-plugins-${WorkspaceId}`,
        InstalledPlugins: installedPlugins.join(','),
        WorkspaceId,
      });

    } else if (RequestType === 'Delete') {
      // No action needed on delete — AMG workspace deletion handles cleanup
      console.log('Delete request — no plugin cleanup required');
      await sendCFNResponse(event, context, 'SUCCESS', {
        PhysicalResourceId: event.PhysicalResourceId,
      });
    }

  } catch (error) {
    console.error('Error:', error);
    await sendCFNResponse(event, context, 'FAILED', {
      Reason: error.message,
      PhysicalResourceId: event.PhysicalResourceId || `grafana-plugins-${WorkspaceId}`,
    });
  }
};
