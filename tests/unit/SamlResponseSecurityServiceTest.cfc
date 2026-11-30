component extends="testbox.system.BaseSpec" {

	function run() {
		describe( "storeAuthnRequestId() / consumeAuthnRequestId()", function(){
			it( "should consume a previously stored request id once", function(){
				var svc       = _getService();
				var requestId = "a" & LCase( CreateUUId() ).reReplace( "[^a-z0-9]", "", "all" );

				svc.storeAuthnRequestId( requestId );

				expect( svc.consumeAuthnRequestId( requestId ) ).toBeTrue();
				expect( svc.consumeAuthnRequestId( requestId ) ).toBeFalse();
			} );

			it( "should return false for an unknown request id", function(){
				var svc = _getService();

				expect( svc.consumeAuthnRequestId( "aunknownrequestid" ) ).toBeFalse();
			} );

			it( "should return false for an empty request id", function(){
				var svc = _getService();

				expect( svc.consumeAuthnRequestId( "" ) ).toBeFalse();
			} );
		} );

		describe( "registerAssertion()", function(){
			it( "should accept an assertion id the first time and reject a replay", function(){
				var svc         = _getService();
				var assertionId = "a" & LCase( CreateUUId() ).reReplace( "[^a-z0-9]", "", "all" );
				var notOnOrAfter = DateAdd( "n", 10, Now() );

				expect( svc.registerAssertion( assertionId=assertionId, notOnOrAfter=notOnOrAfter ) ).toBeTrue();
				expect( svc.registerAssertion( assertionId=assertionId, notOnOrAfter=notOnOrAfter ) ).toBeFalse();
			} );

			it( "should return false for an empty assertion id", function(){
				var svc = _getService();

				expect( svc.registerAssertion( assertionId="", notOnOrAfter=DateAdd( "n", 10, Now() ) ) ).toBeFalse();
			} );
		} );
	}

	private any function _getService() {
		return new samlIdProvider.saml.response.SamlResponseSecurityService( cache=_getFakeCache() );
	}

	private any function _getFakeCache() {
		var data = {};

		return {
			  get = function( required string key ) {
				if ( StructKeyExists( data, arguments.key ) ) {
					return data[ arguments.key ];
				}
				return JavaCast( "null", 0 );
			  }
			, set = function( required string key, required any value, numeric timeout=20 ) {
				data[ arguments.key ] = arguments.value;
			  }
		};
	}

}
