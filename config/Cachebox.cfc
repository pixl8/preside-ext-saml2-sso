component {

	public function configure( cachebox ) {
		arguments.cachebox.caches.samlAssertionReplayCache = arguments.cachebox.caches.samlAssertionReplayCache ?: {
			  provider   = "preside.system.coldboxModifications.cachebox.CacheProvider"
			, properties = {
				  objectDefaultTimeout           = 20
				, objectDefaultLastAccessTimeout = 0
				, useLastAccessTimeouts          = false
				, reapFrequency                  = 5
				, freeMemoryPercentageThreshold  = 0
				, evictionPolicy                 = "LFU"
				, evictCount                     = 200
				, maxObjects                     = 5000
				, objectStore                    = "ConcurrentStore"
			  }
		};
	}

}
