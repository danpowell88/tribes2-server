// Installed by the container: log player joins/leaves in a fixed format to prefs/gamewatch.log
// ("GW_JOIN <name>", "GW_LEAVE <name>"; bots as GW_BOTJOIN/GW_BOTLEAVE). The entrypoint streams that file
// to the container's stdout so external monitors (and `docker logs`) can follow it.
function gwLog(%line)
{
   %f = new FileObject();
   if (%f.openForAppend("prefs/gamewatch.log"))
      %f.writeLine(formatTimeString("yy-mm-dd HH:nn:ss") @ " " @ %line);
   %f.close();
   %f.delete();
   echo(%line);
}

package GameWatchLog
{
   function GameConnection::onConnect(%client, %name, %raceGender, %skin, %voice, %voicePitch)
   {
      parent::onConnect(%client, %name, %raceGender, %skin, %voice, %voicePitch);
      gwLog((%client.isAIControlled() ? "GW_BOTJOIN " : "GW_JOIN ") @ %client.nameBase);
   }

   function GameConnection::onDrop(%client, %reason)
   {
      gwLog((%client.isAIControlled() ? "GW_BOTLEAVE " : "GW_LEAVE ") @ %client.nameBase);
      parent::onDrop(%client, %reason);
   }
};

if (!isActivePackage(GameWatchLog))
{
   activatePackage(GameWatchLog);
   gwLog("GW_START");
}
