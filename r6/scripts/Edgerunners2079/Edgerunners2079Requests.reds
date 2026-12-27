// Global-namespace ScriptableSystemRequest subclasses (NO module header!)
// Required by Patch 2.51 native ScriptableSystem::QueueRequest RTTI lookup ("On" + GetClassName()).

public class Cb2079NpcMeleeConvertRequest extends ScriptableSystemRequest {
    public let npc: wref<NPCPuppet>;
    public let entityId: EntityID;
}

public class Cb2079NpcDeathCleanupRequest extends ScriptableSystemRequest {
    public let entityId: EntityID;
}

public class Cb2079VehicleAttachRequest extends ScriptableSystemRequest {
    public let vehicle: wref<VehicleObject>;
    public let recordId: TweakDBID;
}

public class Cb2079AiRivalSpawnedRequest extends ScriptableSystemRequest {
    public let requestId: Uint32;
    public let vehicle: wref<WheeledObject>;
    public let driver: wref<ScriptedPuppet>;
}

public class Cb2079TrafficAttachRequest extends ScriptableSystemRequest {
    public let vehicle: wref<WheeledObject>;
}

public class Cb2079StreetNcpdSpawnedRequest extends ScriptableSystemRequest {
    public let requestId: Uint32;
    public let vehicle: wref<WheeledObject>;
    public let driver: wref<ScriptedPuppet>;
}
