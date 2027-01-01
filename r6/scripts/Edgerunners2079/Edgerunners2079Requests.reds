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

public class Cb2079VehicleAppChangeRequest extends ScriptableSystemRequest {
    public let vehicle: wref<VehicleObject>;
}

public class Cb2079ReapplyAttachedVehiclesRequest extends ScriptableSystemRequest {
}

public class Cb2079FinalizeFreshStateRequest extends ScriptableSystemRequest {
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

public class Cb2079PursuitDamageRequest extends ScriptableSystemRequest {
    public let kind: Int32;
    public let targetEntityId: EntityID;
    public let otherEntityId: EntityID;
    public let isPreventionTarget: Bool;
    public let hasOtherVehicle: Bool;
    public let magnitude: Float;
    public let worldPos: Vector4;
}

public class Cb2079PursuitVehicleEventRequest extends ScriptableSystemRequest {
    public let eventKind: Int32;
    public let vehicle: wref<VehicleObject>;
    public let entityId: EntityID;
    public let isPrevention: Bool;
}

public class Cb2079RoadblockSpawnedRequest extends ScriptableSystemRequest {
    public let requestId: Uint32;
    public let success: Bool;
    public let vehicles: array<wref<WheeledObject>>;
}
